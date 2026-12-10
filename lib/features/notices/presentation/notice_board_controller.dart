import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/notice.dart';
import '../domain/notice_failure.dart';
import '../domain/notice_repository.dart';
import '../domain/notice_result.dart';
import 'notice_board_state.dart';

part 'notice_board_controller.g.dart';

Duration? _disableAutomaticRetry(int retryCount, Object error) => null;

@Riverpod(retry: _disableAutomaticRetry)
class NoticeBoardController extends _$NoticeBoardController {
  final Map<String, Future<void>> _noticeSaveQueues = {};
  final Map<String, int> _noticeSaveRevisions = {};
  final Map<String, bool> _savedReadStates = {};
  final Set<String> _readOverrides = {};

  NoticeRepository get _repository => ref.read(noticeRepositoryProvider);

  @override
  Future<NoticeBoardState> build() async {
    final result = await _fetchNotices();
    return foldNoticeResult(
      result,
      success: (data) {
        for (final notice in data.notices) {
          _savedReadStates.putIfAbsent(notice.id, () => notice.isRead);
        }
        return NoticeBoardState(
          notices: data.notices,
          serverTime: data.serverTime,
        );
      },
      failure: (failure) => throw NoticeBoardLoadFailure(failure),
    );
  }

  NoticeBoardState? get _current => state.asData?.value;

  NoticeFailure _failureFrom(Object? error) {
    return error is NoticeBoardLoadFailure
        ? error.failure
        : const NoticeFailure.unknown();
  }

  NoticeResult<bool> _unavailableResult() {
    return const NoticeResult.failure(NoticeFailure.unknown());
  }

  void setFilter(NoticeFilter filter) {
    final current = _current;
    if (current != null) {
      state = AsyncData(current.copyWith(filter: filter));
    }
  }

  Future<NoticeResult<bool>> retryLoad() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
    return switch (state) {
      AsyncData<NoticeBoardState>() => const NoticeResult.success(true),
      AsyncError<NoticeBoardState>(:final error) => NoticeResult.failure(
        _failureFrom(error),
      ),
      _ => _unavailableResult(),
    };
  }

  Future<NoticeResult<bool>> refresh() async {
    final before = _current;
    if (before == null) return _unavailableResult();

    final result = await _fetchNotices();
    return foldNoticeResult(
      result,
      success: (response) {
        final latest = _current;
        if (latest == null) return _unavailableResult();

        final latestById = {
          for (final notice in latest.notices) notice.id: notice,
        };
        final notices = response.notices.map((notice) {
          final local = latestById[notice.id];
          if (local != null &&
              (_readOverrides.contains(notice.id) ||
                  latest.pendingNoticeIds.contains(notice.id))) {
            return notice.copyWith(isRead: local.isRead);
          }
          _savedReadStates[notice.id] = notice.isRead;
          return notice;
        }).toList();

        state = AsyncData(
          latest.copyWith(notices: notices, serverTime: response.serverTime),
        );
        return const NoticeResult.success(true);
      },
      failure: (failure) => NoticeResult.failure(failure),
    );
  }

  Future<NoticeResult<bool>> openNotice(String id) async {
    final current = _current;
    if (current == null) return _unavailableResult();

    final notice = _findNotice(current.notices, id);
    if (notice == null) return _unavailableResult();

    state = AsyncData(
      current.copyWith(
        expandedNoticeId: current.expandedNoticeId == id ? null : id,
      ),
    );

    if (notice.isRead || current.pendingNoticeIds.contains(id)) {
      return const NoticeResult.success(true);
    }

    return setNoticeReadState(id, isRead: true);
  }

  Future<NoticeResult<bool>> setNoticeReadState(
    String id, {
    required bool isRead,
  }) async {
    final current = _current;
    if (current == null) return _unavailableResult();
    if (current.isMarkAllPending) return const NoticeResult.success(true);

    final notice = _findNotice(current.notices, id);
    if (notice == null) return _unavailableResult();
    if (notice.isRead == isRead) return const NoticeResult.success(true);

    _savedReadStates.putIfAbsent(id, () => notice.isRead);
    _readOverrides.add(id);
    final revision = (_noticeSaveRevisions[id] ?? 0) + 1;
    _noticeSaveRevisions[id] = revision;
    state = AsyncData(
      current.copyWith(
        notices: _setRead(current.notices, {id}, isRead: isRead),
        pendingNoticeIds: {...current.pendingNoticeIds, id},
      ),
    );

    final completion = Completer<NoticeResult<bool>>();
    late final Future<void> queued;
    Future<void> save() async {
      final result = await _saveNoticeReadState(id, isRead: isRead);
      if (_isSuccess(result)) {
        _savedReadStates[id] = isRead;
      }

      final latest = _current;
      final isLatest = _noticeSaveRevisions[id] == revision;
      if (latest != null && isLatest) {
        final pending = {...latest.pendingNoticeIds}..remove(id);
        state = AsyncData(
          latest.copyWith(
            notices: _isFailure(result)
                ? _restoreReadStates(latest.notices, {id})
                : latest.notices,
            pendingNoticeIds: pending,
          ),
        );
      }

      if (isLatest) _noticeSaveQueues.remove(id);
      completion.complete(
        _isFailure(result) && isLatest
            ? result
            : const NoticeResult.success(true),
      );
    }

    final previous = _noticeSaveQueues[id];
    queued = previous == null ? save() : previous.then((_) => save());
    _noticeSaveQueues[id] = queued;
    unawaited(
      queued.whenComplete(() {
        if (identical(_noticeSaveQueues[id], queued)) {
          _noticeSaveQueues.remove(id);
        }
      }),
    );
    return completion.future;
  }

  Future<NoticeResult<bool>> retryMarkAsRead(String id) async {
    final current = _current;
    if (current == null) return _unavailableResult();
    if (_findNotice(current.notices, id) == null) {
      return _unavailableResult();
    }
    if (current.pendingNoticeIds.contains(id) || current.isMarkAllPending) {
      return const NoticeResult.success(true);
    }

    return setNoticeReadState(id, isRead: true);
  }

  Future<NoticeResult<int>> markAllAsRead() async {
    final current = _current;
    if (current == null) {
      return const NoticeResult.failure(NoticeFailure.unknown());
    }
    if (current.isMarkAllPending || current.pendingNoticeIds.isNotEmpty) {
      return const NoticeResult.success(0);
    }

    final changedIds = current.notices
        .where((notice) => !notice.isRead)
        .map((notice) => notice.id)
        .toSet();
    if (changedIds.isEmpty) return const NoticeResult.success(0);

    _readOverrides.addAll(changedIds);
    for (final notice in current.notices) {
      _savedReadStates.putIfAbsent(notice.id, () => notice.isRead);
    }
    state = AsyncData(
      current.copyWith(
        notices: _setRead(current.notices, changedIds, isRead: true),
        isMarkAllPending: true,
      ),
    );

    return _saveAll(changedIds);
  }

  Future<NoticeResult<int>> retryMarkAllAsRead() async {
    final current = _current;
    if (current == null) {
      return const NoticeResult.failure(NoticeFailure.unknown());
    }
    if (current.isMarkAllPending || current.pendingNoticeIds.isNotEmpty) {
      return const NoticeResult.success(0);
    }

    final changedIds = current.notices
        .where((notice) => !notice.isRead)
        .map((notice) => notice.id)
        .toSet();
    if (changedIds.isEmpty) return const NoticeResult.success(0);

    _readOverrides.addAll(changedIds);
    for (final notice in current.notices) {
      _savedReadStates.putIfAbsent(notice.id, () => notice.isRead);
    }
    state = AsyncData(
      current.copyWith(
        notices: _setRead(current.notices, changedIds, isRead: true),
        isMarkAllPending: true,
      ),
    );
    return _saveAll(changedIds);
  }

  Future<NoticeResult<int>> _saveAll(Set<String> changedIds) async {
    final result = await _saveAllNotices();
    final latest = _current;
    if (latest == null) {
      return const NoticeResult.failure(NoticeFailure.unknown());
    }

    return foldNoticeResult(
      result,
      success: (updated) {
        for (final id in changedIds) {
          _savedReadStates[id] = true;
        }
        state = AsyncData(
          latest.copyWith(
            notices: _setRead(latest.notices, changedIds, isRead: true),
            isMarkAllPending: false,
          ),
        );
        return NoticeResult.success(updated);
      },
      failure: (failure) {
        state = AsyncData(
          latest.copyWith(
            notices: _restoreReadStates(latest.notices, changedIds),
            isMarkAllPending: false,
          ),
        );
        return NoticeResult.failure(failure);
      },
    );
  }

  Notice? _findNotice(List<Notice> notices, String id) {
    for (final notice in notices) {
      if (notice.id == id) return notice;
    }
    return null;
  }

  Future<NoticeResult<NoticesResponse>> _fetchNotices() async {
    try {
      return await _repository.fetchNotices();
    } on Exception {
      return const NoticeResult.failure(NoticeFailure.unknown());
    }
  }

  Future<NoticeResult<bool>> _saveNoticeReadState(
    String id, {
    required bool isRead,
  }) async {
    try {
      return isRead
          ? await _repository.markAsRead(id)
          : await _repository.markAsUnread(id);
    } on Exception {
      return const NoticeResult.failure(NoticeFailure.unknown());
    }
  }

  Future<NoticeResult<int>> _saveAllNotices() async {
    try {
      return await _repository.markAllAsRead();
    } on Exception {
      return const NoticeResult.failure(NoticeFailure.unknown());
    }
  }

  List<Notice> _setRead(
    List<Notice> notices,
    Set<String> ids, {
    required bool isRead,
  }) {
    return notices
        .map(
          (notice) => ids.contains(notice.id)
              ? notice.copyWith(isRead: isRead)
              : notice,
        )
        .toList(growable: false);
  }

  List<Notice> _restoreReadStates(List<Notice> notices, Set<String> ids) {
    return notices
        .map(
          (notice) => ids.contains(notice.id)
              ? notice.copyWith(
                  isRead: _savedReadStates[notice.id] ?? notice.isRead,
                )
              : notice,
        )
        .toList(growable: false);
  }

  bool _isSuccess<T>(NoticeResult<T> result) {
    return foldNoticeResult(
      result,
      success: (_) => true,
      failure: (_) => false,
    );
  }

  bool _isFailure<T>(NoticeResult<T> result) => !_isSuccess(result);
}

class NoticeBoardLoadFailure implements Exception {
  final NoticeFailure failure;

  const NoticeBoardLoadFailure(this.failure);
}
