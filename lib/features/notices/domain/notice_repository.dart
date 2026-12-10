import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'notice.dart';
import 'notice_result.dart';

part 'notice_repository.g.dart';

abstract interface class NoticeRepository {
  Future<NoticeResult<NoticesResponse>> fetchNotices({bool unreadOnly = false});
  Future<NoticeResult<bool>> markAsRead(String id);
  Future<NoticeResult<bool>> markAsUnread(String id);
  Future<NoticeResult<int>> markAllAsRead();
}

@riverpod
NoticeRepository noticeRepository(Ref ref) => throw UnimplementedError();
