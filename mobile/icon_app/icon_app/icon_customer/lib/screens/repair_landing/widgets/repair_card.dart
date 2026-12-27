import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';

/// A white card of the Repair pages, with the soft shadow of the Marketplace.
class RepairCard extends StatelessWidget {
  final BorderRadius radius;
  final EdgeInsets padding;

  /// White, unless given.
  final Color? color;
  final Widget child;

  const RepairCard({
    super.key,
    this.radius = AppRepair.cardR,
    this.padding = EdgeInsets.zero,
    this.color,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color ?? context.colors.surface,
      borderRadius: radius,
      boxShadow: context.market.cardShadow,
    ),
    child: child,
  );
}

/// "View more" under a grid.
class RepairMore extends StatelessWidget {
  final VoidCallback onTap;

  /// What there is more of, for a screen reader: the page has two of these.
  final String what;

  const RepairMore({super.key, required this.onTap, required this.what});

  @override
  Widget build(BuildContext context) => Center(
    child: AppPressable(
      onTap: onTap,
      semanticLabel: 'View more $what',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text('View more', style: AppRepair.more(context.text)),
            ),
            const SizedBox(width: AppSpacing.s4),
            AppIcon(
              AppGlyph.chevronRight,
              size: AppRepair.moreIcon,
              color: context.market.mark,
            ),
          ],
        ),
      ),
    ),
  );
}

/// What could not be loaded, and a way to ask again.
class RepairLoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const RepairLoadError({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.s20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppRepair.hint(context.text),
        ),
        const SizedBox(height: AppSpacing.s12),
        Center(
          child: OutlinedButton(
            onPressed: onRetry,
            child: const Text('Try again'),
          ),
        ),
      ],
    ),
  );
}

/// [count] boxes of one size, [columns] side by side. It does not scroll: the
/// page does.
class RepairGrid extends StatelessWidget {
  final int count;
  final int columns;
  final double gap;
  final double lineGap;
  final Widget Function(BuildContext context, int index) builder;

  const RepairGrid({
    super.key,
    required this.count,
    required this.columns,
    this.gap = 0,
    required this.lineGap,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: lineGap,
    children: [
      for (var from = 0; from < count; from += columns)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: gap,
          children: [
            for (var i = from; i < from + columns; i++)
              Expanded(
                child: i < count ? builder(context, i) : const SizedBox(),
              ),
          ],
        ),
    ],
  );
}
