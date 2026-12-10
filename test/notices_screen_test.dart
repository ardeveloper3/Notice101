import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_minute_school_assessment/core/theme/app_theme.dart';
import 'package:ten_minute_school_assessment/features/notices/domain/debug_switch.dart';
import 'package:ten_minute_school_assessment/features/notices/domain/notice.dart';
import 'package:ten_minute_school_assessment/features/notices/domain/notice_category.dart';
import 'package:ten_minute_school_assessment/features/notices/domain/notice_failure.dart';
import 'package:ten_minute_school_assessment/features/notices/domain/notice_repository.dart';
import 'package:ten_minute_school_assessment/features/notices/domain/notice_result.dart';
import 'package:ten_minute_school_assessment/features/notices/presentation/widgets/notice_card.dart';
import 'package:ten_minute_school_assessment/features/notices/presentation/notices_screen.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('renders read and unread notices and expands in place', (
    tester,
  ) async {
    final repository = FakeNoticeRepository(_response());
    await _pumpScreen(tester, repository);

    expect(find.text('New'), findsOneWidget);
    final unreadTitle = tester.widget<Text>(find.text('Unread notice'));
    final readTitle = tester.widget<Text>(find.text('Read notice'));
    expect(unreadTitle.style?.fontWeight, FontWeight.bold);
    expect(readTitle.style?.fontWeight, FontWeight.normal);
    expect(find.text('Unread body'), findsNothing);

    await tester.tap(find.text('Unread notice'));
    await tester.pumpAndSettle();

    expect(find.text('Unread body'), findsOneWidget);
    expect(find.byType(NoticeCard), findsNWidgets(2));
  });

  testWidgets('shows five skeleton rows while loading', (tester) async {
    final pendingFetch = Completer<NoticeResult<NoticesResponse>>();
    final repository = FakeNoticeRepository(
      _response(),
      fetch: () => pendingFetch.future,
    );
    await _pumpScreen(tester, repository, settle: false);
    await tester.pump();

    expect(find.text('Notices'), findsOneWidget);
    expect(find.byType(Card), findsNWidgets(5));

    pendingFetch.complete(NoticeResult.success(_response()));
    await tester.pumpAndSettle();
    expect(find.text('Unread notice'), findsOneWidget);
  });

  testWidgets('shows the empty state', (tester) async {
    await _pumpScreen(
      tester,
      FakeNoticeRepository(
        NoticesResponse(serverTime: _serverTime, notices: const []),
      ),
    );

    expect(find.text('No notices yet'), findsOneWidget);
    expect(
      find.text('New notices from your school show up here'),
      findsOneWidget,
    );
  });

  testWidgets('shows the error state and retries loading', (tester) async {
    final repository = FakeNoticeRepository(
      _response(),
      fetchResults: [const NoticeResult.failure(NoticeFailure.network())],
    );
    await _pumpScreen(tester, repository);

    expect(find.text("Couldn't load notices"), findsOneWidget);
    expect(find.text('Check your connection and try again.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Unread notice'), findsOneWidget);
  });

  testWidgets('shows caught-up state when unread filter is empty', (
    tester,
  ) async {
    await _pumpScreen(tester, FakeNoticeRepository(_response(allRead: true)));

    await tester.tap(find.text('Unread'));
    await tester.pumpAndSettle();

    expect(find.text("You're all caught up"), findsOneWidget);
  });

  testWidgets('category filters show a translated empty state', (tester) async {
    await _pumpScreen(tester, FakeNoticeRepository(_response()));

    await tester.tap(find.text('Exams'));
    await tester.pumpAndSettle();
    expect(find.byType(NoticeCard), findsOneWidget);

    await tester.tap(find.text('General'));
    await tester.pumpAndSettle();
    expect(find.text('No General notices yet'), findsOneWidget);
  });

  testWidgets('notice exposes a screen reader mark-read action', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    addTearDown(semantics.dispose);
    await _pumpScreen(tester, FakeNoticeRepository(_response()));

    final noticeNode = tester.getSemantics(
      find.bySemanticsLabel('Unread notice, 1 hour ago, Exams, New'),
    );
    expect(
      noticeNode.getSemanticsData().customSemanticsActionIds,
      contains(
        CustomSemanticsAction.getIdentifier(
          const CustomSemanticsAction(label: 'Mark as read'),
        ),
      ),
    );
  });

  testWidgets(
    'swiping read and unread notices toggles state and supports undo',
    (tester) async {
      await _pumpScreen(tester, FakeNoticeRepository(_response()));

      await tester.drag(
        find.byKey(const ValueKey('swipe-read')),
        const Offset(500, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Marked as unread'), findsOneWidget);
      expect(find.text('New'), findsNWidgets(2));

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('New'), findsOneWidget);

      await tester.tap(find.text('Unread'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('swipe-unread')),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text("You're all caught up"), findsOneWidget);
      expect(find.text('Marked as read'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Unread notice'), findsOneWidget);
    },
  );

  testWidgets('undo queues behind a pending swipe save', (tester) async {
    final pendingRead = Completer<NoticeResult<bool>>();
    final repository = FakeNoticeRepository(
      _response(),
      nextMarkAsRead: pendingRead,
    );
    await _pumpScreen(tester, repository);

    await tester.drag(
      find.byKey(const ValueKey('swipe-unread')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Marked as read'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Unread notice'), findsOneWidget);
    expect(repository.markAsUnreadCalls, 0);

    pendingRead.complete(const NoticeResult.success(true));
    await tester.pumpAndSettle();
    expect(repository.markAsUnreadCalls, 1);
    expect(find.text('New'), findsOneWidget);
  });

  testWidgets('failed swipe save rolls back and offers retry', (tester) async {
    final failedRead = Completer<NoticeResult<bool>>()
      ..complete(const NoticeResult.failure(NoticeFailure.server()));
    final repository = FakeNoticeRepository(
      _response(),
      nextMarkAsRead: failedRead,
    );
    await _pumpScreen(tester, repository);

    await tester.drag(
      find.byKey(const ValueKey('swipe-unread')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unread notice'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);
    expect(find.text("Couldn't update notice"), findsOneWidget);

    await tester.tap(find.text('RETRY'));
    await tester.pumpAndSettle();
    expect(repository.markAsReadCalls, 2);
    expect(find.text('New'), findsNothing);
  });

  testWidgets('attachment chip copies the link without opening the notice', (
    tester,
  ) async {
    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText =
              (call.arguments as Map<Object?, Object?>)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final repository = FakeNoticeRepository(_response());
    await _pumpScreen(tester, repository);

    await tester.tap(find.text('Attachment'));
    await tester.pumpAndSettle();

    expect(copiedText, 'https://example.test/notice');
    expect(find.text('Link copied'), findsOneWidget);
    expect(find.text('Unread body'), findsNothing);
    expect(repository.markAsReadCalls, 0);
  });

  testWidgets('keeps notices after refresh failure and retries', (
    tester,
  ) async {
    final response = _response();
    final repository = FakeNoticeRepository(
      response,
      fetchResults: [
        NoticeResult.success(response),
        const NoticeResult.failure(NoticeFailure.network()),
        NoticeResult.success(response),
      ],
    );
    await _pumpScreen(tester, repository);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 320));
    await tester.pumpAndSettle();

    expect(find.text('Unread notice'), findsOneWidget);
    expect(find.text("Couldn't refresh notices"), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Unread notice'), findsOneWidget);
    expect(find.text("Couldn't refresh notices"), findsNothing);
  });

  testWidgets('fits a narrow screen with larger text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpScreen(
      tester,
      FakeNoticeRepository(_response()),
      textScaleFactor: 2,
    );

    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Toggle language'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('অপঠিত নোটিশ'), findsOneWidget);
    expect(find.text('১ ঘণ্টা আগে · পরীক্ষা'), findsOneWidget);
  });

  testWidgets('rolls back a failed save and retries from the snackbar', (
    tester,
  ) async {
    final save = Completer<NoticeResult<bool>>();
    final repository = FakeNoticeRepository(_response(), nextMarkAsRead: save);
    await _pumpScreen(tester, repository);

    await tester.tap(find.text('Unread notice'));
    await tester.pump();
    save.complete(const NoticeResult.failure(NoticeFailure.server()));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't mark as read"), findsOneWidget);
    expect(find.text('New'), findsOneWidget);

    await tester.tap(find.text('RETRY'));
    await tester.pumpAndSettle();

    expect(repository.markAsReadCalls, 2);
    expect(find.text('New'), findsNothing);
  });

  testWidgets('rolls back a failed mark-all and retries from the snackbar', (
    tester,
  ) async {
    final save = Completer<NoticeResult<int>>();
    final repository = FakeNoticeRepository(_response(), nextMarkAll: save);
    await _pumpScreen(tester, repository);

    await tester.tap(find.text('Mark all read'));
    await tester.pump();
    expect(find.text('New'), findsNothing);
    save.complete(const NoticeResult.failure(NoticeFailure.server()));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't mark as read"), findsOneWidget);
    expect(find.text('New'), findsOneWidget);

    await tester.tap(find.text('RETRY'));
    await tester.pumpAndSettle();

    expect(repository.markAllCalls, 2);
    expect(find.text('New'), findsNothing);
  });
}

final _serverTime = DateTime(2026, 12, 10, 21);

NoticesResponse _response({bool allRead = false}) {
  return NoticesResponse(
    serverTime: _serverTime,
    notices: [
      Notice(
        id: 'unread',
        category: NoticeCategory.exams,
        titleEn: 'Unread notice',
        titleBn: 'অপঠিত নোটিশ',
        bodyEn: 'Unread body',
        bodyBn: 'অপঠিত বিবরণ',
        publishedAt: DateTime(2026, 12, 10, 20),
        isRead: allRead,
        link: 'https://example.test/notice',
      ),
      Notice(
        id: 'read',
        category: NoticeCategory.classes,
        titleEn: 'Read notice',
        titleBn: 'পঠিত নোটিশ',
        bodyEn: 'Read body',
        bodyBn: 'পঠিত বিবরণ',
        publishedAt: DateTime(2026, 12, 10, 19),
        isRead: true,
      ),
    ],
  );
}

Future<void> _pumpScreen(
  WidgetTester tester,
  FakeNoticeRepository repository, {
  bool settle = true,
  double textScaleFactor = 1,
}) async {
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('bn')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      assetLoader: _TestTranslationLoader(),
      child: ProviderScope(
        overrides: [
          noticeRepositoryProvider.overrideWithValue(repository),
          debugSwitchProvider.overrideWithValue(FakeDebugSwitch()),
        ],
        child: Builder(
          builder: (context) => MaterialApp(
            theme: AppTheme.light,
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            home: const NoticesScreen(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScaleFactor)),
              child: child!,
            ),
          ),
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    for (
      var frame = 0;
      frame < 10 && find.text('Notices').evaluate().isEmpty;
      frame++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}

class FakeNoticeRepository implements NoticeRepository {
  FakeNoticeRepository(
    this.response, {
    this._fetch,
    List<NoticeResult<NoticesResponse>> fetchResults = const [],
    this.nextMarkAsRead,
    this.nextMarkAll,
  }) : _fetchResults = [...fetchResults];

  final NoticesResponse response;
  final Future<NoticeResult<NoticesResponse>> Function()? _fetch;
  final List<NoticeResult<NoticesResponse>> _fetchResults;
  Completer<NoticeResult<bool>>? nextMarkAsRead;
  Completer<NoticeResult<int>>? nextMarkAll;
  Completer<NoticeResult<bool>>? nextMarkUnread;
  int markAsReadCalls = 0;
  int markAsUnreadCalls = 0;
  int markAllCalls = 0;

  @override
  Future<NoticeResult<NoticesResponse>> fetchNotices({
    bool unreadOnly = false,
  }) async {
    if (_fetch != null) return _fetch();
    if (_fetchResults.isNotEmpty) {
      final result = _fetchResults.removeAt(0);
      return foldNoticeResult(
        result,
        success: (value) => NoticeResult.success(
          unreadOnly
              ? value.copyWith(
                  notices: value.notices
                      .where((notice) => !notice.isRead)
                      .toList(),
                )
              : value,
        ),
        failure: NoticeResult.failure,
      );
    }
    return NoticeResult.success(
      unreadOnly
          ? response.copyWith(
              notices: response.notices
                  .where((notice) => !notice.isRead)
                  .toList(),
            )
          : response,
    );
  }

  @override
  Future<NoticeResult<bool>> markAsRead(String id) async {
    markAsReadCalls++;
    final completer = nextMarkAsRead;
    nextMarkAsRead = null;
    if (completer != null) return completer.future;
    return const NoticeResult.success(true);
  }

  @override
  Future<NoticeResult<int>> markAllAsRead() async {
    markAllCalls++;
    final completer = nextMarkAll;
    nextMarkAll = null;
    if (completer != null) return completer.future;
    return const NoticeResult.success(1);
  }

  @override
  Future<NoticeResult<bool>> markAsUnread(String id) async {
    markAsUnreadCalls++;
    final completer = nextMarkUnread;
    nextMarkUnread = null;
    if (completer != null) return completer.future;
    return const NoticeResult.success(true);
  }
}

class FakeDebugSwitch implements DebugSwitch {
  @override
  bool get shouldFailNext => false;

  @override
  void reset() {}

  @override
  void triggerFailure() {}
}

class _TestTranslationLoader extends AssetLoader {
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async {
    final json = File('$path/${locale.languageCode}.json').readAsStringSync();
    return jsonDecode(json) as Map<String, dynamic>;
  }
}
