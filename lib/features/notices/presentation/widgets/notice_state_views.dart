import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../domain/notice_category.dart';

class NoticeLoadingView extends StatelessWidget {
  const NoticeLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Skeletonizer(
        enabled: true,
        effect: ShimmerEffect(
          baseColor: colors.surfaceContainerHigh,
          highlightColor: colors.surfaceContainerLowest,
        ),
        child: ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.m),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: 5,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.s),
          itemBuilder: (context, index) => Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.m),
              child: Row(
                children: [
                  Container(
                    width: AppSpacing.xxl,
                    height: AppSpacing.xxl,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusM),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('skeleton_title'.tr()),
                        const SizedBox(height: AppSpacing.s),
                        Text('skeleton_time'.tr()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NoticeEmptyView extends StatelessWidget {
  const NoticeEmptyView({
    super.key,
    required this.caughtUp,
    this.emptyCategory,
  });

  final bool caughtUp;
  final NoticeCategory? emptyCategory;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: AppSpacing.xxl,
              backgroundColor: colors.primaryContainer,
              child: Icon(
                Icons.campaign_outlined,
                size: AppSpacing.l,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: AppSpacing.m),
            Text(
              caughtUp
                  ? 'all_caught_up'.tr()
                  : emptyCategory == null
                  ? 'no_notices_yet'.tr()
                  : 'no_category_notices'.tr(args: [emptyCategory!.name.tr()]),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (!caughtUp) ...[
              const SizedBox(height: AppSpacing.s),
              Text(
                'new_notices_description'.tr(),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class NoticeErrorView extends StatelessWidget {
  const NoticeErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: AppSpacing.xxl,
              backgroundColor: colors.errorContainer,
              child: Icon(
                Icons.warning_amber_rounded,
                size: AppSpacing.l,
                color: colors.onErrorContainer,
              ),
            ),
            const SizedBox(height: AppSpacing.m),
            Text(
              'couldnt_load_notices'.tr(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.s),
            Text(
              'check_connection'.tr(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.m),
            SizedBox(
              height: AppSpacing.xxl,
              child: FilledButton(
                onPressed: onRetry,
                child: Text('retry'.tr()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
