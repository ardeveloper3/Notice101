import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_minute_school_assessment/features/notices/data/debug_switch_impl.dart';
import 'package:ten_minute_school_assessment/features/notices/data/mock_http_adapter.dart';
import 'package:ten_minute_school_assessment/features/notices/data/mock_notice_store.dart';
import 'package:ten_minute_school_assessment/features/notices/data/notice_repository_impl.dart';
import 'package:ten_minute_school_assessment/features/notices/domain/notice.dart';
import 'package:ten_minute_school_assessment/features/notices/domain/notice_failure.dart';
import 'package:ten_minute_school_assessment/features/notices/domain/notice_result.dart';

import 'notice_repository_test.mocks.dart';

@GenerateMocks([Connectivity])
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late NoticeRepositoryImpl repository;
  late Dio dio;
  late SharedPreferences prefs;
  late MockConnectivity mockConnectivity;
  late DebugSwitchImpl debugSwitch;
  late MockNoticeStore noticeStore;

  setUp(() async {
    // Mock SharedPreferences
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    noticeStore = MockNoticeStore.fromPreferences(prefs);

    // Mock Connectivity
    mockConnectivity = MockConnectivity();
    when(mockConnectivity.checkConnectivity())
        .thenAnswer((_) async => [ConnectivityResult.wifi]);

    // Mock Dio with Adapter
    dio = Dio();
    dio.httpClientAdapter = MockHttpClientAdapter(
      store: noticeStore,
      getDelay: Duration.zero,
      postDelay: Duration.zero,
    );

    debugSwitch = DebugSwitchImpl();

    repository = NoticeRepositoryImpl(
      dio: dio,
      prefs: prefs,
      connectivity: mockConnectivity,
      debugSwitch: debugSwitch,
      store: noticeStore,
    );
  });

  test('12 notices load correctly', () async {
    final result = await repository.fetchNotices();
    foldNoticeResult<NoticesResponse, void>(
      result,
      success: (data) {
        expect(data.notices.length, 12);
        expect(data.notices.first.id, 'n_001');
        expect(data.notices.where((notice) => !notice.isRead).length, 6);
        expect(
          data.notices.firstWhere((notice) => notice.id == '6').link,
          'https://school.edu/exams/practical',
        );
      },
      failure: (f) => fail('Should have succeeded'),
    );
  });

  test('Unread filter returns only unread notices', () async {
    final result = await repository.fetchNotices(unreadOnly: true);
    foldNoticeResult<NoticesResponse, void>(
      result,
      success: (data) {
        for (final notice in data.notices) {
          expect(notice.isRead, isFalse);
        }
      },
      failure: (f) => fail('Should have succeeded'),
    );
  });

  test('Marking one as read persists the state', () async {
    final markResult = await repository.markAsRead('n_001');
    expect(
      foldNoticeResult(markResult, success: (_) => true, failure: (_) => false),
      isTrue,
    );

    final restoredStore = MockNoticeStore.fromPreferences(prefs);
    final restoredDio = Dio()
      ..httpClientAdapter = MockHttpClientAdapter(
        store: restoredStore,
        getDelay: Duration.zero,
        postDelay: Duration.zero,
      );
    final newRepo = NoticeRepositoryImpl(
      dio: restoredDio,
      prefs: prefs,
      connectivity: mockConnectivity,
      debugSwitch: debugSwitch,
      store: restoredStore,
    );

    final result = await newRepo.fetchNotices();
    foldNoticeResult<NoticesResponse, void>(
      result,
      success: (data) {
        final notice1 = data.notices.firstWhere((n) => n.id == 'n_001');
        expect(notice1.isRead, isTrue);
      },
      failure: (f) => fail('Should have succeeded'),
    );

    final unreadResult = await newRepo.fetchNotices(unreadOnly: true);
    foldNoticeResult<NoticesResponse, void>(
      unreadResult,
      success: (data) {
        expect(data.notices.any((notice) => notice.id == 'n_001'), isFalse);
        expect(data.notices.every((notice) => !notice.isRead), isTrue);
      },
      failure: (f) => fail('Should have succeeded'),
    );
  });

  test('Marking a JSON-read notice unread persists across a restart', () async {
    final result = await repository.markAsUnread('n_002');
    expect(
      foldNoticeResult(result, success: (_) => true, failure: (_) => false),
      isTrue,
    );

    final restoredStore = MockNoticeStore.fromPreferences(prefs);
    final restoredRepository = NoticeRepositoryImpl(
      dio: Dio()
        ..httpClientAdapter = MockHttpClientAdapter(
          store: restoredStore,
          getDelay: Duration.zero,
          postDelay: Duration.zero,
        ),
      prefs: prefs,
      connectivity: mockConnectivity,
      debugSwitch: debugSwitch,
      store: restoredStore,
    );

    final fetchResult = await restoredRepository.fetchNotices();
    foldNoticeResult<NoticesResponse, void>(
      fetchResult,
      success: (data) {
        expect(
          data.notices.firstWhere((notice) => notice.id == 'n_002').isRead,
          isFalse,
        );
      },
      failure: (_) => fail('Should have succeeded'),
    );
  });

  test('Mark all as read updates all notices', () async {
    final result = await repository.markAllAsRead();
    expect(
      foldNoticeResult(result, success: (count) => count, failure: (_) => -1),
      6,
    );

    final fetchResult = await repository.fetchNotices();
    foldNoticeResult<NoticesResponse, void>(
      fetchResult,
      success: (data) {
        expect(data.notices.every((n) => n.isRead), isTrue);
      },
      failure: (f) => fail('Should have succeeded'),
    );
  });

  test('Debug switch fails exactly one call', () async {
    debugSwitch.triggerFailure();

    // First call should fail
    final result1 = await repository.fetchNotices();
    foldNoticeResult(
      result1,
      success: (_) => fail('Should have failed'),
      failure: (f) => expect(
        foldNoticeFailure(
          f,
          network: () => false,
          server: () => false,
          unknown: () => false,
          debug: () => true,
        ),
        isTrue,
      ),
    );

    // Second call should succeed
    final result2 = await repository.fetchNotices();
    expect(
      foldNoticeResult(result2, success: (_) => true, failure: (_) => false),
      isTrue,
    );
  });

  test('A failed save does not update memory or preferences', () async {
    debugSwitch.triggerFailure();

    final result = await repository.markAsRead('n_001');
    foldNoticeResult(
      result,
      success: (_) => fail('Should have failed'),
      failure: (failure) => expect(
        foldNoticeFailure(
          failure,
          network: () => false,
          server: () => false,
          unknown: () => false,
          debug: () => true,
        ),
        isTrue,
      ),
    );

    expect(noticeStore.readIds, isEmpty);
    expect(prefs.getStringList(MockNoticeStore.readIdsPreferenceKey), isNull);
  });

  test(
    'A server-rejected save does not update memory or preferences',
    () async {
      final result = await repository.markAsRead('unknown');
      expect(
        foldNoticeResult(result, success: (_) => true, failure: (_) => false),
        isFalse,
      );
      expect(noticeStore.readIds, isEmpty);
      expect(prefs.getStringList(MockNoticeStore.readIdsPreferenceKey), isNull);
    },
  );

  test('Fails when no connection', () async {
    when(mockConnectivity.checkConnectivity())
        .thenAnswer((_) async => [ConnectivityResult.none]);

    final result = await repository.fetchNotices();
    foldNoticeResult(
      result,
      success: (_) => fail('Should have failed'),
      failure: (f) => expect(
        foldNoticeFailure(
          f,
          network: () => true,
          server: () => false,
          unknown: () => false,
          debug: () => false,
        ),
        isTrue,
      ),
    );
  });
}
