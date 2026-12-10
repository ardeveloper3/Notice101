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
  NoticeRepository get _repository => ref.read(noticeRepositoryProvider);

  @override
  Future<NoticeBoardState> build() async {
    final result = await _fetchNotices();
    return foldNoticeResult(
      result,
      success: (data) =>
          NoticeBoardState(notices: data.notices, serverTime: data.serverTime),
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

        final latestReadIds = latest.notices
            .where((notice) => notice.isRead)
            .map((notice) => notice.id)
            .toSet();
        final notices = response.notices.map((notice) {
          if (notice.isRead || latestReadIds.contains(notice.id)) {
            return notice.copyWith(isRead: true);
          }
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

    return _saveNoticeAsRead(id);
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

    return _saveNoticeAsRead(id);
  }

  Future<NoticeResult<bool>> _saveNoticeAsRead(String id) async {
    final current = _current;
    if (current == null) return _unavailableResult();

    state = AsyncData(
      current.copyWith(
        notices: _setRead(current.notices, {id}, isRead: true),
        pendingNoticeIds: {...current.pendingNoticeIds, id},
      ),
    );

    final result = await _saveOne(id);
    final latest = _current;
    if (latest == null) return result;

    final pending = {...latest.pendingNoticeIds}..remove(id);
    return foldNoticeResult(
      result,
      success: (_) {
        state = AsyncData(latest.copyWith(pendingNoticeIds: pending));
        return const NoticeResult.success(true);
      },
      failure: (failure) {
        state = AsyncData(
          latest.copyWith(
            notices: _setRead(latest.notices, {id}, isRead: false),
            pendingNoticeIds: pending,
          ),
        );
        return NoticeResult.failure(failure);
      },
    );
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
        state = AsyncData(
          latest.copyWith(
            notices: _setRead(
              latest.notices,
              latest.notices.map((notice) => notice.id).toSet(),
              isRead: true,
            ),
            isMarkAllPending: false,
          ),
        );
        return NoticeResult.success(updated);
      },
      failure: (failure) {
        state = AsyncData(
          latest.copyWith(
            notices: _setRead(latest.notices, changedIds, isRead: false),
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

  Future<NoticeResult<bool>> _saveOne(String id) async {
    try {
      return await _repository.markAsRead(id);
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
}

class NoticeBoardLoadFailure implements Exception {
  final NoticeFailure failure;

  const NoticeBoardLoadFailure(this.failure);
}
