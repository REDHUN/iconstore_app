import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../quote_breakdown.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The offer, on black, with the phone it is for.
///
/// The one figure the whole flow exists to produce, given the page's only
/// dark surface so that nothing else competes with it.
/// ─────────────────────────────────────────────────────────────────────────────
class SellQuoteSummaryCard extends StatelessWidget {
  final Map<String, dynamic> model;
  final Map<String, dynamic> variant;
  final num price;

  const SellQuoteSummaryCard({
    super.key,
    required this.model,
    required this.variant,
    required this.price,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    return AppCard(
      color: colors.surfaceInverse,
      bordered: false,
      radius: AppRadius.hero,
      padding: const EdgeInsets.all(AppSpacing.s20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${model['display_name']}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall.copyWith(color: colors.textOnInverse),
                ),
                Text(
                  '${variant['name']}',
                  style: text.bodySmall.copyWith(
                    color: colors.textOnInverseMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                const Eyebrow('Your selling price', onInverse: true),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  inr(price),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.priceLarge.copyWith(color: colors.textOnInverse),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          SizedBox(
            width: AppSize.swatch * 2,
            child: AppImagePanel(
              url: model['image']?.toString(),
              bordered: false,
              radius: AppRadius.small,
              emptyLabel: '',
            ),
          ),
        ],
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// What the exchange does to the price of the phone being bought.
///
/// Shown only in exchange mode, where the seller's real question is not "what
/// is my phone worth" but "what do I pay now".
/// ─────────────────────────────────────────────────────────────────────────────
class ExchangeEffectRow extends StatelessWidget {
  final String productName;
  final String? productImage;
  final num productPrice;
  final num credit;

  const ExchangeEffectRow({
    super.key,
    required this.productName,
    required this.productPrice,
    required this.credit,
    this.productImage,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final after = productPrice - credit;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s12),
      radius: AppRadius.panel,
      child: Row(
        children: [
          SizedBox(
            width: AppSize.swatch,
            child: AppImagePanel(
              url: productImage,
              bordered: false,
              radius: AppRadius.small,
              emptyLabel: '',
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$productName after exchange',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall,
                ),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.s8,
                  children: [
                    Text(inr(productPrice), style: text.priceWas),
                    Text(inr(after < 0 ? 0 : after), style: text.price),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12,
              vertical: AppSpacing.s8,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceInverse,
              borderRadius: AppRadius.chipR,
            ),
            child: Text(
              '\u2212${inr(credit)}',
              style: text.badge.copyWith(color: colors.textOnInverse),
            ),
          ),
        ],
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// "How we got here": the max price, every reason it moved, and the total.
///
/// Collapsible, and open by default. A seller who has just been told their
/// phone is worth a fifth of what they hoped deserves the reasons in front of
/// them, not behind a tap — but once they have read it, they can put it away.
///
/// The arithmetic is [QuoteBreakdown]'s, not this widget's. All it does is
/// draw what it is handed, which is why the column always reaches the figure
/// in the black card.
/// ─────────────────────────────────────────────────────────────────────────────
class SellQuoteDeductionsCard extends StatelessWidget {
  final QuoteBreakdown breakdown;

  const SellQuoteDeductionsCard({super.key, required this.breakdown});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    Widget line(String reason, String amount, Color ink, Widget? dot) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (dot != null) ...[dot, const SizedBox(width: AppSpacing.s8)],
              Expanded(child: Text(reason, style: text.body)),
              const SizedBox(width: AppSpacing.s12),
              Text(amount, style: text.bodyStrong.copyWith(color: ink)),
            ],
          ),
        );

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      radius: AppRadius.panel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          line(
            breakdown.baseLabel,
            inr(breakdown.base),
            colors.textPrimary,
            null,
          ),
          for (final l in breakdown.lines) ...[
            Divider(height: AppSize.hairline, color: colors.borderHairline),
            line(
              l.reason,
              // The sign is spelled out, so a bonus and a deduction are told
              // apart by a character and not only by a colour.
              '${l.isBonus ? '+' : '\u2212'}${inr(l.amount.abs())}',
              l.isBonus ? colors.success : colors.danger,
              _Dot(colour: l.isBonus ? colors.success : colors.danger),
            ),
          ],
          Divider(height: AppSize.hairline, color: colors.borderHairline),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
            child: Row(
              children: [
                Expanded(child: Text('You get', style: text.label)),
                Text(inr(breakdown.total), style: text.price),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color colour;

  const _Dot({required this.colour});

  @override
  Widget build(BuildContext context) {
    final line = context.text.body;
    return Padding(
      // Sits on the first line's optical centre rather than its top, so a
      // reason that wraps to two lines keeps its mark beside the first.
      padding: EdgeInsets.only(
        top:
            (MediaQuery.textScalerOf(context).scale(line.fontSize!) *
                    (line.height ?? 1.2) -
                AppSpacing.s8) /
            2,
      ),
      child: Container(
        width: AppSpacing.s8,
        height: AppSpacing.s8,
        decoration: BoxDecoration(color: colour, shape: BoxShape.circle),
      ),
    );
  }
}
