import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../notice_board_state.dart';
import 'notice_time_label.dart';

class NoticeFilterChips extends StatelessWidget {
  const NoticeFilterChips({
    required this.filter,
    required this.unreadCount,
    required this.onSelected,
    super.key,
  });

  final NoticeFilter filter;
  final int unreadCount;
  final ValueChanged<NoticeFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final labels = {
      NoticeFilter.all: 'all'.tr(),
      NoticeFilter.unread: 'unread'.tr(),
      NoticeFilter.exams: 'exams'.tr(),
      NoticeFilter.classes: 'classes'.tr(),
      NoticeFilter.general: 'general'.tr(),
    };

    final theme = Theme.of(context);

    return Wrap(
      spacing: AppSpacing.s,
      runSpacing: AppSpacing.s,
      children: NoticeFilter.values
          .map((option) {
            final selected = filter == option;
            return Semantics(
              selected: selected,
              child: FilterChip(
                materialTapTargetSize: MaterialTapTargetSize.padded,
                showCheckmark: false,
                selected: selected,
                // Explicitly set colors for both selected and unselected states
                labelStyle: TextStyle(
                  color: selected
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurface.withOpacity(0.7),
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  fontSize: 14,
                ),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(labels[option]!),
                    if (option == NoticeFilter.unread) ...[
                      const SizedBox(width: AppSpacing.s),
                      _UnreadCountBadge(
                        count: unreadCount,
                        isSelected: selected,
                      ),
                    ],
                  ],
                ),
                onSelected: (_) => onSelected(option),
              ),
            );
          })
          .toList(growable: false),
    );
  }
}

class _UnreadCountBadge extends StatelessWidget {
  const _UnreadCountBadge({
    required this.count,
    required this.isSelected,
  });

  final int count;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        // High contrast badge background when chip is selected
        color: isSelected ? Colors.white : colors.primaryContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
      ),
      child: Text(
        localizeNoticeDigits(count, context.locale.languageCode),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isSelected ? colors.primary : colors.onPrimaryContainer,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}
