import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/app_icons/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/notice.dart';
import '../../domain/notice_category.dart';
import 'notice_time_label.dart';

class NoticeCard extends StatelessWidget {
  const NoticeCard({
    required this.notice,
    required this.serverTime,
    required this.expanded,
    required this.onTap,
    required this.onToggleRead,
    required this.onCopyLink,
    required this.canChangeReadState,
    super.key,
  });

  final Notice notice;
  final DateTime serverTime;
  final bool expanded;
  final VoidCallback onTap;
  final VoidCallback onToggleRead;
  final VoidCallback onCopyLink;
  final bool canChangeReadState;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final noticeTheme = theme.extension<NoticeThemeExtension>();

    final isBangla = context.locale.languageCode == 'bn';
    final title = isBangla ? notice.titleBn : notice.titleEn;
    final body = isBangla ? notice.bodyBn : notice.bodyEn;
    final category = notice.category.name.tr();
    final time = formatNoticeTime(
      publishedAt: notice.publishedAt,
      serverTime: serverTime,
      languageCode: context.locale.languageCode,
    );

    final semanticLabel = [
      title,
      time,
      category,
      if (!notice.isRead) 'new'.tr(),
      if (expanded) body,
    ].join(', ');

    final toggleLabel = notice.isRead
        ? 'mark_as_unread'.tr()
        : 'mark_as_read'.tr();

    // Use tinted background for unread, pure surface for read
    final cardBgColor = notice.isRead
        ? (noticeTheme?.readCardColor ?? colors.surface)
        : (noticeTheme?.unreadCardColor ??
              colors.primaryContainer.withOpacity(0.1));

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: cardBgColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusL),
        side: BorderSide(
          color: notice.isRead
              ? colors.outlineVariant.withOpacity(0.5)
              : colors.primary.withOpacity(0.1),
        ),
      ),
      child: Opacity(
        // Fade out the entire content if it's read to match the "decreased" look
        opacity: notice.isRead ? 0.6 : 1.0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              container: true,
              button: true,
              expanded: expanded,
              label: semanticLabel,
              hint: 'toggle_notice_hint'.tr(),
              onTap: onTap,
              customSemanticsActions: canChangeReadState
                  ? {CustomSemanticsAction(label: toggleLabel): onToggleRead}
                  : null,
              child: ExcludeSemantics(
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.m),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _CategoryIcon(
                          category: notice.category,
                          isRead: notice.isRead,
                        ),
                        const SizedBox(width: AppSpacing.m),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: colors.onSurface,
                                  fontWeight: notice.isRead
                                      ? FontWeight.w500
                                      : FontWeight.bold,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '$time · $category',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeInOut,
                                alignment: Alignment.topCenter,
                                child: expanded
                                    ? Padding(
                                        padding: const EdgeInsets.only(
                                          top: AppSpacing.m,
                                        ),
                                        child: Text(
                                          body,
                                          style: theme.textTheme.bodyLarge
                                              ?.copyWith(
                                                color: colors.onSurface
                                                    .withOpacity(0.8),
                                              ),
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        ),
                        if (!notice.isRead) ...[
                          const SizedBox(width: AppSpacing.s),
                          Text(
                            'new'.tr(),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (notice.link != null)
              Padding(
                padding: const EdgeInsets.only(
                  left: AppSpacing.m,
                  right: AppSpacing.m,
                  bottom: AppSpacing.m,
                ),
                child: ActionChip(
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  avatar: Icon(
                    Icons.attach_file,
                    size: 16,
                    color: colors.primary,
                  ),
                  label: Text('attachment'.tr()),
                  labelStyle: TextStyle(
                    color: colors.onSurface.withOpacity(0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  backgroundColor: colors.surfaceVariant.withOpacity(0.4),
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  onPressed: onCopyLink,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({required this.category, required this.isRead});

  final NoticeCategory category;
  final bool isRead;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, icon) = switch (category) {
      NoticeCategory.exams => (colors.primaryContainer, AppIcon.MicrophoneIcon),
      NoticeCategory.classes => (
        colors.secondaryContainer,
        AppIcon.VideoCameraIcon,
      ),
      NoticeCategory.general => (
        colors.tertiaryContainer,
        AppIcon.documentIcon,
      ),
    };

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        // Desaturate background if read
        color: isRead
            ? background.withOpacity(0.3)
            : background.withOpacity(0.7),
        borderRadius: BorderRadius.circular(AppSpacing.radiusM),
      ),
      alignment: Alignment.center,
      child: Opacity(
        opacity: isRead ? 0.5 : 1.0,
        child: Image.asset(icon, width: 24, height: 24),
      ),
    );
  }
}
