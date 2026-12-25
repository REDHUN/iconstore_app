import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';
import 'budget_steps.dart';
import 'home_heading.dart';

/// Shop by budget: a row of price chips — Under ₹10k, Under ₹15k, Under ₹20k.
///
/// Chips rather than tiles. A budget is one short phrase and a destination,
/// which is exactly what a chip is; the pastel tiles it replaces each carried
/// a picture and a sub-head for a fact that fits in three words, and the six
/// pastels were the last colours in the app that answered to nothing in the
/// palette.
///
/// A layout that asks for `steps` gets [BudgetSteps] instead.
class BudgetGridSection extends StatelessWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  const BudgetGridSection({
    super.key,
    required this.section,
    required this.onAction,
  });

  static NavActionModel _actionOf(Map<String, dynamic> item) =>
      item['action'] is Map
      ? NavActionModel.fromJson(item['action'])
      : NavActionModel(
          type: 'price_range',
          minPrice: (item['min_price'] as num?)?.toDouble(),
          maxPrice: (item['max_price'] as num?)?.toDouble(),
          title: '${item['title'] ?? ''}'.trim(),
        );

  BudgetStep _step(Map<String, dynamic> item) {
    final words = item['subtitle'] is String
        ? (item['subtitle'] as String).trim()
        : '';
    final amount = '${item['title'] ?? ''}'.trim();
    return (
      words: words,
      amount: amount,
      ground: item['bg_color'],
      ink: item['text_color'],
      onTap: () => onAction(_stepAction(words, amount, item)),
    );
  }

  /// A step's title is only its amount, and "₹35k" over a list does not say
  /// whether that is the least or the most. The list is headed by both words.
  static NavActionModel _stepAction(
    String words,
    String amount,
    Map<String, dynamic> item,
  ) {
    final action = _actionOf(item);
    if (action.type != 'price_range' || (action.title ?? amount) != amount) {
      return action;
    }
    return NavActionModel(
      type: action.type,
      minPrice: action.minPrice,
      maxPrice: action.maxPrice,
      title: '$words $amount'.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = section.items;
    if (items.isEmpty) return const SizedBox.shrink();

    final cfg = section.config;

    if (cfg.displayStyle == 'steps' && BudgetSteps.fits(items.length)) {
      final headed = HomeHeading.shownFor(section);
      return BudgetSteps(
        title: headed ? section.title : null,
        subtitle: headed ? section.subtitle : null,
        link: headed && cfg.showViewAll && section.action.type != 'none'
            ? HeadingLink(
                label: cfg.viewAllLabel,
                title: section.title!,
                onTap: () => onAction(section.action),
              )
            : null,
        steps: [for (final item in items) _step(item)],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cfg.showHeader && (section.title ?? '').isNotEmpty) ...[
          SectionHeader(
            title: section.title!,
            subtitle: section.subtitle,
            actionLabel: cfg.viewAllLabel,
            onAction: cfg.showViewAll && section.action.type != 'none'
                ? () => onAction(section.action)
                : null,
          ),
          const SizedBox(height: AppSpacing.heading),
        ],
        SizedBox(
          height: AppSize.minTap,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: AppSpacing.pageH,
            itemCount: items.length,
            clipBehavior: Clip.none,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s8),
            itemBuilder: (_, i) {
              final item = items[i];
              final title = '${item['title'] ?? ''}'.trim();
              return AppFilterChip(
                label: title,
                onTap: () => onAction(_actionOf(item)),
              );
            },
          ),
        ),
      ],
    );
  }
}
