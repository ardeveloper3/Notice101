import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ten_minute_school_assessment/features/notices/domain/notice.dart';
import 'package:ten_minute_school_assessment/features/notices/domain/notice_category.dart';
import 'package:ten_minute_school_assessment/features/notices/domain/notice_failure.dart';
import 'package:ten_minute_school_assessment/features/notices/domain/notice_repository.dart';
import 'package:ten_minute_school_assessment/features/notices/domain/notice_result.dart';
import 'package:ten_minute_school_assessment/features/notices/presentation/notice_board_controller.dart';
import 'package:ten_minute_school_assessment/features/notices/presentation/notice_board_state.dart';

void main() {
  group('NoticeBoardController', () {
    late FakeNoticeRepository repository;
    late ProviderContainer container;
    late NoticeBoardController controller;

    setUp(() async {
      repository = FakeNoticeRepository(_initialResponse());
      container = ProviderContainer(
        overrides: [noticeRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      container.listen(noticeBoardControllerProvider, (_, _) {});
      await container.read(noticeBoardControllerProvider.future);
      controller = container.read(noticeBoardControllerProvider.notifier);
    });

    test(
      'marks a notice read immediately and rolls it back on failure',
      () async {
        final save = Completer<NoticeResult<bool>>();
        repository.nextMarkAsRead = save;

        final action = controller.openNotice('unread-1');
        expect(_state(container).unreadCount, 1);
        expect(_state(container).pendingNoticeIds, {'unread-1'});
        save.complete(const NoticeResult.failure(NoticeFailure.server()));

        final result = await action;
        expect(_isFailure(result), isTrue);
        expect(_state(container).unreadCount, 2);
        expect(_state(container).pendingNoticeIds, isEmpty);
        expect(_notice(container, 'unread-1').isRead, isFalse);
      },
    );

    test('retries a failed mark-read action', () async {
      repository.nextMarkAsRead = Completer<NoticeResult<bool>>()
        ..complete(const NoticeResult.failure(NoticeFailure.server()));
      await controller.openNotice('unread-1');

      final retrySave = Completer<NoticeResult<bool>>();
      repository.nextMarkAsRead = retrySave;
      final retry = controller.retryMarkAsRead('unread-1');
      expect(repository.markAsReadCalls, 2);
      expect(_notice(container, 'unread-1').isRead, isTrue);
      retrySave.complete(const NoticeResult.success(true));

      expect(_isSuccess(await retry), isTrue);
      expect(_notice(container, 'unread-1').isRead, isTrue);
      expect(_state(container).pendingNoticeIds, isEmpty);
    });

    test('ignores a second tap while that notice save is pending', () async {
      final save = Completer<NoticeResult<bool>>();
      repository.nextMarkAsRead = save;

      final firstTap = controller.openNotice('unread-1');
      final secondTap = await controller.openNotice('unread-1');

      expect(repository.markAsReadCalls, 1);
      expect(_isSuccess(secondTap), isTrue);
      save.complete(const NoticeResult.success(true));
      await firstTap;
    });

    test('queues undo behind a pending save for the same notice', () async {
      final markRead = Completer<NoticeResult<bool>>();
      final markUnread = Completer<NoticeResult<bool>>();
      repository.markAsReadCompleters['unread-1'] = markRead;
      repository.markAsUnreadCompleters['unread-1'] = markUnread;

      final firstSave = controller.setNoticeReadState('unread-1', isRead: true);
      final undoSave = controller.setNoticeReadState('unread-1', isRead: false);

      expect(_notice(container, 'unread-1').isRead, isFalse);
      expect(repository.markAsReadCalls, 1);
      expect(repository.markAsUnreadCalls, 0);

      markRead.complete(const NoticeResult.success(true));
      expect(_isSuccess(await firstSave), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(repository.markAsUnreadCalls, 1);

      markUnread.complete(const NoticeResult.success(true));
      expect(_isSuccess(await undoSave), isTrue);
      expect(_notice(container, 'unread-1').isRead, isFalse);
      expect(_state(container).pendingNoticeIds, isEmpty);
    });

    test('mark-all rolls back only notices it changed', () async {
      final save = Completer<NoticeResult<int>>();
      repository.nextMarkAll = save;

      final action = controller.markAllAsRead();
      expect(_state(container).unreadCount, 0);
      expect(_state(container).isMarkAllPending, isTrue);
      save.complete(const NoticeResult.failure(NoticeFailure.server()));

      expect(_isFailure(await action), isTrue);
      expect(_state(container).unreadCount, 2);
      expect(_notice(container, 'read-1').isRead, isTrue);
      expect(_state(container).isMarkAllPending, isFalse);
    });

    test('does not send a second mark-all save while one is pending', () async {
      final save = Completer<NoticeResult<int>>();
      repository.nextMarkAll = save;

      final first = controller.markAllAsRead();
      final second = await controller.markAllAsRead();
      expect(repository.markAllCalls, 1);
      expect(_isSuccess(second), isTrue);

      save.complete(const NoticeResult.success(2));
      expect(_isSuccess(await first), isTrue);
    });

    test('mark-all is blocked while an individual save is pending', () async {
      final save = Completer<NoticeResult<bool>>();
      repository.markAsReadCompleters['unread-1'] = save;

      final markAction = controller.openNotice('unread-1');
      final markAll = await controller.markAllAsRead();

      expect(repository.markAllCalls, 0);
      expect(_isSuccess(markAll), isTrue);
      save.complete(const NoticeResult.success(true));
      await markAction;
    });

    test('a failed save cannot roll back another successful notice', () async {
      final failedSave = Completer<NoticeResult<bool>>();
      final successfulSave = Completer<NoticeResult<bool>>();
      repository.markAsReadCompleters
        ..['unread-1'] = failedSave
        ..['unread-2'] = successfulSave;

      final failedAction = controller.openNotice('unread-1');
      final successfulAction = controller.openNotice('unread-2');
      successfulSave.complete(const NoticeResult.success(true));
      await successfulAction;
      failedSave.complete(const NoticeResult.failure(NoticeFailure.server()));

      expect(_isFailure(await failedAction), isTrue);
      expect(_notice(container, 'unread-1').isRead, isFalse);
      expect(_notice(container, 'unread-2').isRead, isTrue);
      expect(_state(container).unreadCount, 1);
    });

    test('refresh preserves a read while its save is pending', () async {
      final save = Completer<NoticeResult<bool>>();
      repository.nextMarkAsRead = save;
      final markAction = controller.openNotice('unread-1');
      final refreshResponse = Completer<NoticeResult<NoticesResponse>>();
      repository.nextFetch = refreshResponse;

      final refresh = controller.refresh();
      refreshResponse.complete(NoticeResult.success(_initialResponse()));
      expect(_isSuccess(await refresh), isTrue);
      expect(_notice(container, 'unread-1').isRead, isTrue);
      expect(_state(container).pendingNoticeIds, {'unread-1'});

      save.complete(const NoticeResult.success(true));
      expect(_isSuccess(await markAction), isTrue);
      expect(_notice(container, 'unread-1').isRead, isTrue);
    });

    test(
      'failed refresh keeps the current list and reports its failure',
      () async {
        repository.fetchBehaviors.add(
          () async => const NoticeResult.failure(NoticeFailure.network()),
        );

        final result = await controller.refresh();

        expect(_isFailure(result), isTrue);
        expect(_state(container).notices, hasLength(3));
        expect(_state(container).unreadCount, 2);
      },
    );

    test(
      'unread filter keeps an expanded notice until it is collapsed',
      () async {
        await controller.openNotice('unread-1');
        controller.setFilter(NoticeFilter.unread);

        expect(
          _state(container).visibleNotices.map((notice) => notice.id),
          contains('unread-1'),
        );
        expect(_state(container).unreadCount, 1);

        await controller.openNotice('unread-1');
        expect(
          _state(container).visibleNotices.map((notice) => notice.id),
          isNot(contains('unread-1')),
        );
      },
    );

    test(
      'load error stays visible until retry successfully loads data',
      () async {
        final failedRepository = FakeNoticeRepository(_initialResponse())
          ..fetchBehaviors.add(
            () async => const NoticeResult.failure(NoticeFailure.debug()),
          );
        final failedContainer = ProviderContainer(
          overrides: [
            noticeRepositoryProvider.overrideWithValue(failedRepository),
          ],
        );
        addTearDown(failedContainer.dispose);
        failedContainer.listen(noticeBoardControllerProvider, (_, _) {});

        await expectLater(
          failedContainer.read(noticeBoardControllerProvider.future),
          throwsA(isA<NoticeBoardLoadFailure>()),
        );
        expect(
          failedContainer.read(noticeBoardControllerProvider),
          isA<AsyncError<NoticeBoardState>>(),
        );

        final retryResponse = Completer<NoticeResult<NoticesResponse>>();
        failedRepository.nextFetch = retryResponse;
        final failedController = failedContainer.read(
          noticeBoardControllerProvider.notifier,
        );
        final retry = failedController.retryLoad();
        expect(
          failedContainer.read(noticeBoardControllerProvider),
          isA<AsyncLoading<NoticeBoardState>>(),
        );
        retryResponse.complete(NoticeResult.success(_initialResponse()));

        expect(_isSuccess(await retry), isTrue);
        expect(_state(failedContainer).notices, hasLength(3));
      },
    );
  });
}

NoticeBoardState _state(ProviderContainer container) {
  return container.read(noticeBoardControllerProvider).requireValue;
}

Notice _notice(ProviderContainer container, String id) {
  return _state(container).notices.firstWhere((notice) => notice.id == id);
}

bool _isSuccess<T>(NoticeResult<T> result) {
  return foldNoticeResult(result, success: (_) => true, failure: (_) => false);
}

bool _isFailure<T>(NoticeResult<T> result) {
  return foldNoticeResult(result, success: (_) => false, failure: (_) => true);
}

NoticesResponse _initialResponse() {
  final now = DateTime(2026, 12, 10, 21);
  return NoticesResponse(
    serverTime: now,
    notices: [
      _noticeData('unread-1', isRead: false),
      _noticeData('read-1', isRead: true),
      _noticeData('unread-2', isRead: false),
    ],
  );
}

Notice _noticeData(String id, {required bool isRead}) {
  return Notice(
    id: id,
    category: NoticeCategory.general,
    titleEn: 'Title $id',
    titleBn: 'শিরোনাম $id',
    bodyEn: 'Body $id',
    bodyBn: 'বিবরণ $id',
    publishedAt: DateTime(2026, 12, 10, 20),
    isRead: isRead,
  );
}

class FakeNoticeRepository implements NoticeRepository {
  NoticesResponse response;
  final List<Future<NoticeResult<NoticesResponse>> Function()> fetchBehaviors =
      [];
  Completer<NoticeResult<NoticesResponse>>? nextFetch;
  Completer<NoticeResult<bool>>? nextMarkAsRead;
  Completer<NoticeResult<int>>? nextMarkAll;
  final Map<String, Completer<NoticeResult<bool>>> markAsReadCompleters = {};
  final Map<String, Completer<NoticeResult<bool>>> markAsUnreadCompleters = {};
  int markAsReadCalls = 0;
  int markAsUnreadCalls = 0;
  int markAllCalls = 0;

  FakeNoticeRepository(this.response);

  @override
  Future<NoticeResult<NoticesResponse>> fetchNotices({
    bool unreadOnly = false,
  }) async {
    if (fetchBehaviors.isNotEmpty) return fetchBehaviors.removeAt(0)();

    final completer = nextFetch;
    nextFetch = null;
    final result = completer == null
        ? NoticeResult.success(response)
        : await completer.future;
    return _filterResult(result, unreadOnly);
  }

  @override
  Future<NoticeResult<bool>> markAsRead(String id) async {
    markAsReadCalls++;
    final completer = markAsReadCompleters.remove(id) ?? nextMarkAsRead;
    nextMarkAsRead = null;
    final result = completer == null
        ? const NoticeResult<bool>.success(true)
        : await completer.future;
    if (_isSuccess(result)) {
      response = response.copyWith(
        notices: response.notices
            .map(
              (notice) =>
                  notice.id == id ? notice.copyWith(isRead: true) : notice,
            )
            .toList(),
      );
    }
    return result;
  }

  @override
  Future<NoticeResult<bool>> markAsUnread(String id) async {
    markAsUnreadCalls++;
    final completer = markAsUnreadCompleters.remove(id);
    final result = completer == null
        ? const NoticeResult<bool>.success(true)
        : await completer.future;
    if (_isSuccess(result)) {
      response = response.copyWith(
        notices: response.notices
            .map(
              (notice) =>
                  notice.id == id ? notice.copyWith(isRead: false) : notice,
            )
            .toList(),
      );
    }
    return result;
  }

  @override
  Future<NoticeResult<int>> markAllAsRead() async {
    markAllCalls++;
    final completer = nextMarkAll;
    nextMarkAll = null;
    final count = response.notices.where((notice) => !notice.isRead).length;
    final result = completer == null
        ? NoticeResult<int>.success(count)
        : await completer.future;
    if (_isSuccess(result)) {
      response = response.copyWith(
        notices: response.notices
            .map((notice) => notice.copyWith(isRead: true))
            .toList(),
      );
    }
    return result;
  }

  NoticeResult<NoticesResponse> _filterResult(
    NoticeResult<NoticesResponse> result,
    bool unreadOnly,
  ) {
    if (!unreadOnly) return result;
    return foldNoticeResult(
      result,
      success: (data) => NoticeResult.success(
        data.copyWith(
          notices: data.notices.where((notice) => !notice.isRead).toList(),
        ),
      ),
      failure: (failure) => NoticeResult.failure(failure),
    );
  }
}
