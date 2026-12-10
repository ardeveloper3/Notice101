import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/debug_switch.dart';
import '../domain/notice.dart';
import '../domain/notice_failure.dart';
import '../domain/notice_repository.dart';
import '../domain/notice_result.dart';
import 'mock_notice_store.dart';
import 'notice_dto.dart';

class NoticeRepositoryImpl implements NoticeRepository {
  final Dio dio;
  final SharedPreferences prefs;
  final Connectivity connectivity;
  final DebugSwitch debugSwitch;
  final MockNoticeStore store;

  NoticeRepositoryImpl({
    required this.dio,
    required this.prefs,
    required this.connectivity,
    required this.debugSwitch,
    required this.store,
  });

  Set<String> _getReadIds() {
    return store.readIds;
  }

  Future<bool> _saveReadStates({
    required Set<String> readIds,
    required Set<String> unreadIds,
  }) async {
    return prefs.setStringList(MockNoticeStore.readStatesPreferenceKey, [
      ...readIds.map((id) => 'r:$id'),
      ...unreadIds.map((id) => 'u:$id'),
    ]);
  }

  Future<bool> _hasConnection() async {
    final result = await connectivity.checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  @override
  Future<NoticeResult<NoticesResponse>> fetchNotices({
    bool unreadOnly = false,
  }) async {
    if (!await _hasConnection()) {
      return const NoticeResult.failure(NoticeFailure.network());
    }

    if (debugSwitch.shouldFailNext) {
      debugSwitch.reset();
      return const NoticeResult.failure(NoticeFailure.debug());
    }

    try {
      final response = await dio.get(
        '/notices',
        queryParameters: unreadOnly ? {'filter': 'unread'} : null,
      );

      final dto = NoticesResponseDto.fromJson(response.data);

      return NoticeResult.success(dto.toDomain());
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout) {
        return const NoticeResult.failure(NoticeFailure.network());
      }
      return const NoticeResult.failure(NoticeFailure.server());
    } catch (e) {
      return const NoticeResult.failure(NoticeFailure.unknown());
    }
  }

  @override
  Future<NoticeResult<bool>> markAsRead(String id) async {
    return _setReadState(id, isRead: true);
  }

  @override
  Future<NoticeResult<bool>> markAsUnread(String id) async {
    return _setReadState(id, isRead: false);
  }

  Future<NoticeResult<bool>> _setReadState(
    String id, {
    required bool isRead,
  }) async {
    if (!await _hasConnection()) {
      return const NoticeResult.failure(NoticeFailure.network());
    }

    if (debugSwitch.shouldFailNext) {
      debugSwitch.reset();
      return const NoticeResult.failure(NoticeFailure.debug());
    }

    try {
      await dio.post('/notices/$id/${isRead ? 'read' : 'unread'}');

      final newReadIds = Set<String>.from(_getReadIds());
      final newUnreadIds = Set<String>.from(store.unreadIds);
      if (isRead) {
        newReadIds.add(id);
        newUnreadIds.remove(id);
      } else {
        newReadIds.remove(id);
        newUnreadIds.add(id);
      }

      final saved = await _saveReadStates(
        readIds: newReadIds,
        unreadIds: newUnreadIds,
      );
      if (!saved) {
        return const NoticeResult.failure(NoticeFailure.server());
      }
      store.replaceReadStates(readIds: newReadIds, unreadIds: newUnreadIds);

      return const NoticeResult.success(true);
    } on DioException {
      return const NoticeResult.failure(NoticeFailure.server());
    } catch (e) {
      return const NoticeResult.failure(NoticeFailure.unknown());
    }
  }

  @override
  Future<NoticeResult<int>> markAllAsRead() async {
    if (!await _hasConnection()) {
      return const NoticeResult.failure(NoticeFailure.network());
    }

    if (debugSwitch.shouldFailNext) {
      debugSwitch.reset();
      return const NoticeResult.failure(NoticeFailure.debug());
    }

    try {
      final fetchResult = await fetchNotices();
      return await foldNoticeResult(
        fetchResult,
        success: (data) async {
          final response = await dio.post('/notices/read-all');
          final updated = response.data['updated'];
          if (updated is! int) {
            return const NoticeResult.failure(NoticeFailure.server());
          }

          final newReadIds = Set<String>.from(_getReadIds())
            ..addAll(data.notices.map((notice) => notice.id));
          final newUnreadIds = Set<String>.from(store.unreadIds)
            ..removeAll(data.notices.map((notice) => notice.id));
          final saved = await _saveReadStates(
            readIds: newReadIds,
            unreadIds: newUnreadIds,
          );
          if (!saved) {
            return const NoticeResult.failure(NoticeFailure.server());
          }
          store.replaceReadStates(readIds: newReadIds, unreadIds: newUnreadIds);

          return NoticeResult.success(updated);
        },
        failure: (failure) async => NoticeResult.failure(failure),
      );
    } on DioException {
      return const NoticeResult.failure(NoticeFailure.server());
    } catch (e) {
      return const NoticeResult.failure(NoticeFailure.unknown());
    }
  }
}
