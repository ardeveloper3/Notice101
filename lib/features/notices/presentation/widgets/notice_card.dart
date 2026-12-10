import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/theme/app_spacing.dart';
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
    final colors = Theme.of(context).colorScheme;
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

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusL),
        side: BorderSide(color: colors.outlineVariant),
      ),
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
                      _CategoryIcon(category: notice.category),
                      const SizedBox(width: AppSpacing.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: notice.isRead
                                        ? colors.onSurfaceVariant
                                        : colors.onSurface,
                                    fontWeight: notice.isRead
                                        ? FontWeight.normal
                                        : FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '$time · $category',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: colors.onSurfaceVariant),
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
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyLarge
                                            ?.copyWith(color: colors.onSurface),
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
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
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
                bottom: AppSpacing.s,
              ),
              child: ActionChip(
                materialTapTargetSize: MaterialTapTargetSize.padded,
                avatar: const Icon(Icons.attach_file, size: 18),
                label: Text('attachment'.tr()),
                onPressed: onCopyLink,
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({required this.category});

  final NoticeCategory category;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground, icon) = switch (category) {
      NoticeCategory.exams => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
        Icons.campaign_outlined,
      ),
      NoticeCategory.classes => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
        Icons.video_library_outlined,
      ),
      NoticeCategory.general => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
        Icons.description_outlined,
      ),
    };

    return Container(
      width: AppSpacing.xxl,
      height: AppSpacing.xxl,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusM),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: foreground),
    );
  }
}
