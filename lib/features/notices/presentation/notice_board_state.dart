import 'package:freezed_annotation/freezed_annotation.dart';

import '../domain/notice.dart';
import '../domain/notice_category.dart';

part 'notice_board_state.freezed.dart';

enum NoticeFilter { all, unread, exams, classes, general }

@freezed
abstract class NoticeBoardState with _$NoticeBoardState {
  const NoticeBoardState._();

  const factory NoticeBoardState({
    required List<Notice> notices,
    required DateTime serverTime,
    @Default(NoticeFilter.all) NoticeFilter filter,
    String? expandedNoticeId,
    @Default(<String>{}) Set<String> pendingNoticeIds,
    @Default(false) bool isMarkAllPending,
  }) = _NoticeBoardState;

  List<Notice> get visibleNotices {
    final visible = notices.where((notice) {
      return switch (filter) {
        NoticeFilter.all => true,
        NoticeFilter.unread => !notice.isRead || notice.id == expandedNoticeId,
        NoticeFilter.exams => notice.category == NoticeCategory.exams,
        NoticeFilter.classes => notice.category == NoticeCategory.classes,
        NoticeFilter.general => notice.category == NoticeCategory.general,
      };
    }).toList();
    visible.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    return visible;
  }

  int get unreadCount => notices.where((notice) => !notice.isRead).length;

  bool get isEmpty => visibleNotices.isEmpty;
}
