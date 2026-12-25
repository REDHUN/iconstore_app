import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show AppHaptics;
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// Search before anything has been typed: what this shopper looked for last,
/// and what everyone looks for.
class SearchLanding extends StatelessWidget {
  final List<String> recentSearches;
  final List<String> suggestedBrands;
  final ValueChanged<String> onSelectQuery;
  final VoidCallback onClearHistory;

  const SearchLanding({
    super.key,
    required this.recentSearches,
    required this.suggestedBrands,
    required this.onSelectQuery,
    required this.onClearHistory,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(
        top: AppSpacing.s24,
        bottom: AppSpacing.section,
      ),
      children: [
        if (recentSearches.isNotEmpty) ...[
          SectionHeader(
            title: 'Recent searches',
            actionLabel: 'Clear',
            onAction: onClearHistory,
          ),
          const SizedBox(height: AppSpacing.s8),
          for (final q in recentSearches)
            AppPressable(
              onTap: () {
                AppHaptics.tap();
                onSelectQuery(q);
              },
              semanticLabel: 'Search again for $q',
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                  vertical: AppSpacing.s12,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.history_rounded,
                      size: AppSize.icon,
                      color: colors.textTertiary,
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Text(
                        q,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.body,
                      ),
                    ),
                    Icon(
                      Icons.north_west_rounded,
                      size: AppSize.iconSm,
                      color: colors.textTertiary,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.section),
        ],
        const SectionHeader(title: 'Popular searches', onAction: null),
        const SizedBox(height: AppSpacing.heading),
        Padding(
          padding: AppSpacing.pageH,
          child: Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final s in suggestedBrands)
                AppFilterChip(label: s, onTap: () => onSelectQuery(s)),
            ],
          ),
        ),
      ],
    );
  }
}
