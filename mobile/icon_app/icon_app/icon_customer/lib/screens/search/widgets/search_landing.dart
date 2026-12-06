import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show AppHaptics;
import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../core/design.dart';

/// Landing state of Search showing recent query history and suggested popular brands.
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
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(
        top: IconSpace.xl,
        bottom: IconSpace.section,
      ),
      children: [
        if (recentSearches.isNotEmpty) ...[
          IconSectionHeader(
            'Recent searches',
            actionLabel: 'Clear',
            onAction: onClearHistory,
          ),
          const SizedBox(height: IconSpace.sm),
          for (final q in recentSearches)
            ListTile(
              dense: true,
              leading: const Icon(Icons.history_rounded, size: IconSize.icon),
              title: Text(q, style: IconType.body),
              trailing: const Icon(
                Icons.north_west_rounded,
                size: IconSize.iconSm,
              ),
              onTap: () {
                AppHaptics.tap();
                onSelectQuery(q);
              },
            ),
          const SizedBox(height: IconSpace.section),
        ],
        const IconSectionHeader('Popular searches'),
        const SizedBox(height: IconSpace.heading),
        Padding(
          padding: IconSpace.screenH,
          child: Wrap(
            spacing: IconSpace.sm,
            runSpacing: IconSpace.sm,
            children: [
              for (final s in suggestedBrands)
                IconBrandChip(
                  label: s,
                  selected: false,
                  onTap: () => onSelectQuery(s),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
