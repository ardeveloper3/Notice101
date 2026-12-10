import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../domain/debug_switch.dart';
import '../domain/notice_category.dart';
import '../domain/notice_result.dart';
import 'notice_board_controller.dart';
import 'notice_board_state.dart';
import 'widgets/notice_card.dart';
import 'widgets/notice_filter_chips.dart';
import 'widgets/notice_state_views.dart';

class NoticesScreen extends ConsumerStatefulWidget {
  const NoticesScreen({super.key});

  @override
  ConsumerState<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends ConsumerState<NoticesScreen> {
  @override
  Widget build(BuildContext context) {
    final board = ref.watch(noticeBoardControllerProvider);
    final data = board.asData?.value;
    final isSavePending =
        data?.isMarkAllPending == true ||
        (data?.pendingNoticeIds.isNotEmpty ?? false);
    final canMarkAll = (data?.unreadCount ?? 0) > 0 && !isSavePending;
    final compactHeader =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.25;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: compactHeader ? AppSpacing.xxl * 2 + AppSpacing.m : null,
        title: compactHeader
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'notices'.tr(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _languageToggle(),
                      if (kDebugMode) _debugMenu(),
                    ],
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: _markAllButton(canMarkAll),
                  ),
                ],
              )
            : Text(
                'notices'.tr(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        actions: compactHeader
            ? null
            : [
                _markAllButton(canMarkAll),
                _languageToggle(),
                if (kDebugMode) _debugMenu(),
              ],
      ),
      body: board.when(
        data: (state) => _buildNoticeContent(state),
        loading: () => const NoticeLoadingView(),
        error: (_, _) =>
            NoticeErrorView(onRetry: () => unawaited(_retryLoad())),
      ),
    );
  }

  Widget _markAllButton(bool enabled) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSpacing.xxl * 3),
      child: TextButton(
        onPressed: enabled ? () => unawaited(_markAllAsRead()) : null,
        style: TextButton.styleFrom(
          minimumSize: const Size(0, AppSpacing.xxl),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s),
        ),
        child: Text(
          'mark_all_read'.tr(),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.end,
        ),
      ),
    );
  }

  Widget _languageToggle() {
    return IconButton(
      tooltip: 'toggle_language'.tr(),
      onPressed: _toggleLanguage,
      icon: const Icon(Icons.translate),
    );
  }

  Widget _debugMenu() {
    return PopupMenuButton<_DebugAction>(
      tooltip: 'debug_menu'.tr(),
      onSelected: _onDebugAction,
      itemBuilder: (context) => [
        PopupMenuItem(
          value: _DebugAction.failNext,
          child: Text('fail_next_load_or_save_once'.tr()),
        ),
        PopupMenuItem(
          value: _DebugAction.reload,
          child: Text('reload_screen'.tr()),
        ),
      ],
    );
  }

  Widget _buildNoticeContent(NoticeBoardState state) {
    final notices = state.visibleNotices;
    final caughtUp =
        notices.isEmpty &&
        state.filter == NoticeFilter.unread &&
        state.notices.isNotEmpty;
    final emptyCategory = switch (state.filter) {
      NoticeFilter.exams => NoticeCategory.exams,
      NoticeFilter.classes => NoticeCategory.classes,
      NoticeFilter.general => NoticeCategory.general,
      _ => null,
    };

    return RefreshIndicator(
      semanticsLabel: 'refresh_notices'.tr(),
      onRefresh: _refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.m,
                AppSpacing.s,
                AppSpacing.m,
                AppSpacing.m,
              ),
              child: NoticeFilterChips(
                filter: state.filter,
                unreadCount: state.unreadCount,
                onSelected: (filter) => ref
                    .read(noticeBoardControllerProvider.notifier)
                    .setFilter(filter),
              ),
            ),
          ),
          if (notices.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: NoticeEmptyView(
                caughtUp: caughtUp,
                emptyCategory: emptyCategory,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.m,
                0,
                AppSpacing.m,
                AppSpacing.m,
              ),
              sliver: SliverList.separated(
                itemCount: notices.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: AppSpacing.s),
                itemBuilder: (context, index) {
                  final notice = notices[index];
                  return Dismissible(
                    key: ValueKey('swipe-${notice.id}'),
                    direction: DismissDirection.horizontal,
                    background: _swipeBackground(context, markAsRead: false),
                    secondaryBackground: _swipeBackground(
                      context,
                      markAsRead: true,
                    ),
                    confirmDismiss: (direction) async {
                      final markAsRead =
                          direction == DismissDirection.endToStart;
                      if (state.isMarkAllPending ||
                          markAsRead == notice.isRead) {
                        return false;
                      }
                      unawaited(
                        _changeReadState(notice.id, isRead: markAsRead),
                      );
                      return false;
                    },
                    child: NoticeCard(
                      notice: notice,
                      serverTime: state.serverTime,
                      expanded: state.expandedNoticeId == notice.id,
                      canChangeReadState: !state.isMarkAllPending,
                      onTap: () => unawaited(_openNotice(notice.id)),
                      onToggleRead: () => unawaited(
                        _changeReadState(notice.id, isRead: !notice.isRead),
                      ),
                      onCopyLink: notice.link == null
                          ? () {}
                          : () => unawaited(_copyLink(notice.link!)),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openNotice(String id) async {
    final controller = ref.read(noticeBoardControllerProvider.notifier);
    final result = await controller.openNotice(id);
    if (_isFailure(result)) {
      _showSaveFailure(() => controller.retryMarkAsRead(id));
    }
  }

  Future<void> _markAllAsRead() async {
    final controller = ref.read(noticeBoardControllerProvider.notifier);
    final result = await controller.markAllAsRead();
    if (_isFailure(result)) {
      _showSaveFailure(controller.retryMarkAllAsRead);
    }
  }

  Future<void> _changeReadState(
    String id, {
    required bool isRead,
    bool showUndo = true,
  }) async {
    final controller = ref.read(noticeBoardControllerProvider.notifier);
    final save = controller.setNoticeReadState(id, isRead: isRead);
    if (showUndo) {
      _showSnackbar(
        message: isRead ? 'marked_as_read'.tr() : 'marked_as_unread'.tr(),
        action: 'undo'.tr(),
        onPressed: () => unawaited(_changeReadState(id, isRead: !isRead)),
      );
    }

    if (_isFailure(await save)) {
      _showReadStateFailure(id, isRead);
    }
  }

  void _showReadStateFailure(String id, bool isRead) {
    _showSnackbar(
      message: 'couldnt_update_notice'.tr(),
      action: 'retry_action'.tr(),
      onPressed: () =>
          unawaited(_changeReadState(id, isRead: isRead, showUndo: false)),
    );
  }

  Widget _swipeBackground(BuildContext context, {required bool markAsRead}) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      alignment: markAsRead
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
      color: markAsRead ? colors.primaryContainer : colors.secondaryContainer,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            markAsRead
                ? Icons.mark_email_read_outlined
                : Icons.mark_email_unread_outlined,
            color: markAsRead
                ? colors.onPrimaryContainer
                : colors.onSecondaryContainer,
          ),
          const SizedBox(width: AppSpacing.s),
          Text(
            markAsRead ? 'mark_as_read'.tr() : 'mark_as_unread'.tr(),
            style: TextStyle(
              color: markAsRead
                  ? colors.onPrimaryContainer
                  : colors.onSecondaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copyLink(String link) async {
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    _showSnackbar(message: 'link_copied'.tr());
  }

  Future<void> _retryLoad() async {
    await ref.read(noticeBoardControllerProvider.notifier).retryLoad();
  }

  Future<void> _refresh() async {
    final controller = ref.read(noticeBoardControllerProvider.notifier);
    final result = await controller.refresh();
    if (_isFailure(result)) {
      _showRefreshFailure();
    }
  }

  void _showSaveFailure<T>(Future<NoticeResult<T>> Function() retry) {
    _showSnackbar(
      message: 'couldnt_mark_as_read'.tr(),
      action: 'retry_action'.tr(),
      onPressed: () async {
        if (_isFailure(await retry())) {
          _showSaveFailure(retry);
        }
      },
    );
  }

  void _showRefreshFailure() {
    _showSnackbar(
      message: 'refresh_failed'.tr(),
      action: 'retry'.tr(),
      onPressed: () => unawaited(_refresh()),
    );
  }

  void _showSnackbar({
    required String message,
    String? action,
    VoidCallback? onPressed,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 4),
        persist: false,
        action: action == null || onPressed == null
            ? null
            : SnackBarAction(label: action, onPressed: onPressed),
      ),
    );
  }

  void _toggleLanguage() {
    final languageCode = context.locale.languageCode;
    context.setLocale(Locale(languageCode == 'en' ? 'bn' : 'en'));
  }

  void _onDebugAction(_DebugAction action) {
    switch (action) {
      case _DebugAction.failNext:
        ref.read(debugSwitchProvider).triggerFailure();
      case _DebugAction.reload:
        unawaited(_retryLoad());
    }
  }
}

bool _isFailure<T>(NoticeResult<T> result) {
  return foldNoticeResult(result, success: (_) => false, failure: (_) => true);
}

enum _DebugAction { failNext, reload }
