import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../theme/theme.dart';

/// How big a price is drawn.
enum PriceSize {
  /// 16 px. Under a tinted home card.
  small,

  /// 17 px. A flash sale card.
  sale,

  /// 19 px. A product card, a list row.
  card,

  /// 30 px. A product page.
  page,

  /// 44 px. The exchange quote, where the number is the whole screen.
  hero,
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A price, the MRP it is struck down from, and what that saves.
///
/// All three are one widget because they are one fact, and a shopper reads them
/// as one: ₹62,999, was ₹79,900, 21% off. Splitting them let the product page
/// show a saving that did not match its own two prices.
///
/// The number animates when it changes — picking 256 GB on a product page
/// slides the new price in rather than swapping it — so a price that moved
/// because of something the shopper did is visibly a consequence of it.
///
/// Money is formatted by [inr], the one formatter in the app, so every rupee
/// figure on every screen is grouped the Indian way: ₹1,18,000, not ₹118,000.
/// ─────────────────────────────────────────────────────────────────────────────
class PriceBlock extends StatelessWidget {
  /// What the phone costs now.
  final num price;

  /// The MRP, struck through. Null, zero, or anything at or below [price]
  /// draws nothing — a "saving" of ₹0 is noise, and a negative one is a bug
  /// the shopper should not have to see.
  final num? mrp;

  /// The percentage off, when the server has worked it out. Null lets the
  /// block compute it from the two prices.
  final int? savingPct;

  /// Prefixes "From", for a phone whose variants are not all one price.
  final bool from;

  final PriceSize size;

  /// Lays the MRP under the price instead of beside it, for a narrow card.
  final bool stacked;

  /// Spells the saving out in rupees — "You save ₹16,901" — under the prices.
  /// The product page does; a card has no room.
  final bool showSavingAmount;

  /// White-on-dark, for a price on a hero card.
  final bool onInverse;

  /// Draws "21% off" beside the struck MRP.
  ///
  /// Off on a product card, which states the same figure as a badge on the
  /// photograph: a shopper who has already read "21% Off" in the corner does
  /// not need it again two lines down, and dropping it is what lets the price
  /// and the MRP it is struck from share one line on a 160 dp tile.
  final bool showPercentOff;

  const PriceBlock({
    super.key,
    required this.price,
    this.mrp,
    this.savingPct,
    this.from = false,
    this.size = PriceSize.card,
    this.stacked = false,
    this.showSavingAmount = false,
    this.onInverse = false,
    this.showPercentOff = true,
  });

  /// Whether there is a real discount to show.
  bool get _hasSaving => (mrp ?? 0) > price && price > 0;

  int get _pct {
    if (savingPct != null && savingPct! > 0) return savingPct!;
    if (!_hasSaving) return 0;
    return (((mrp! - price) / mrp!) * 100).round();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    final priceStyle = switch (size) {
      PriceSize.small => text.priceSmall,
      PriceSize.sale => AppHome.salePrice(text),
      PriceSize.card => text.price,
      PriceSize.page => text.priceLarge,
      PriceSize.hero => text.displayHero,
    }.copyWith(color: onInverse ? colors.textOnInverse : colors.textPrimary);

    final amount = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        if (from) ...[
          Text(
            'From',
            style: text.caption.copyWith(
              color: onInverse
                  ? colors.textOnInverseMuted
                  : colors.textTertiary,
            ),
          ),
          const SizedBox(width: AppSpacing.s4),
        ],
        Flexible(
          child: AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotion.standard),
            switchInCurve: AppMotion.curve,
            transitionBuilder: (child, animation) => SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.35),
                end: Offset.zero,
              ).animate(animation),
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: Text(
              inr(price),
              key: ValueKey(price),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: priceStyle,
            ),
          ),
        ),
      ],
    );

    if (!_hasSaving) {
      return Semantics(
        label: '${from ? 'From ' : ''}${inr(price)}',
        child: ExcludeSemantics(child: amount),
      );
    }

    final struck = Text(
      inr(mrp),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: onInverse
          ? text.priceWas.copyWith(
              color: colors.textOnInverseMuted,
              decorationColor: colors.textOnInverseMuted,
            )
          : text.priceWas,
    );

    final off = Text(
      '$_pct% off',
      maxLines: 1,
      style: text.caption.copyWith(
        color: colors.success,
        fontWeight: FontWeight.w600,
      ),
    );

    final secondary = showPercentOff
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: struck),
              const SizedBox(width: AppSpacing.s8),
              off,
            ],
          )
        : struck;

    return Semantics(
      label: [
        '${from ? 'From ' : ''}${inr(price)}',
        'was ${inr(mrp)}',
        '$_pct percent off',
      ].join(', '),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (stacked) ...[
              amount,
              const SizedBox(height: AppSpacing.s4),
              secondary,
            ] else if (size == PriceSize.small || size == PriceSize.sale)
              // Both at their own width. The small card draws the line a touch
              // smaller when two long prices will not fit it, so that neither
              // figure is ever cut.
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  amount,
                  const SizedBox(width: AppSpacing.s8),
                  secondary,
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  // The share follows what is in the second slot. A row
                  // divides its space between flexible children by flex and
                  // never lends one child the other's, so on a 160 dp card an
                  // even split truncated "₹24,999" to "₹24,9…" while the
                  // struck MRP beside it sat in space it did not need — there
                  // the price takes five eighths and what is struck through
                  // gives way first. When the percentage is shown too the
                  // second slot carries two figures and earns its half back.
                  Flexible(flex: showPercentOff ? 1 : 5, child: amount),
                  const SizedBox(width: AppSpacing.s8),
                  Flexible(flex: showPercentOff ? 1 : 3, child: secondary),
                ],
              ),
            if (showSavingAmount) ...[
              const SizedBox(height: AppSpacing.s4),
              Text(
                'You save ${inr(mrp! - price)}',
                style: text.bodySmall.copyWith(
                  color: colors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
