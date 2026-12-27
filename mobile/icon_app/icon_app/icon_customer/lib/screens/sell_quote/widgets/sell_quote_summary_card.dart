import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show AppHaptics;
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/fit_labels.dart';
import '../../repair_landing/widgets/repair_card.dart';
import '../../repair_landing/widgets/repair_phone_photo.dart';
import '../quote_breakdown.dart';

/// Whether the words are so large that what stands side by side goes under each
/// other.
bool _roomy(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > AppSell.roomyScale;

/// ─────────────────────────────────────────────────────────────────────────────
/// The offer, with the phone it is for.
///
/// The one figure the whole flow exists to produce, on the page's only ground of
/// its own so that nothing else competes with it.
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
    final text = context.text;
    final quiet = AppSell.priceQuiet(context.colors);
    final roomy = _roomy(context);
    final high = roomy ? AppSell.pricePhotoSmall : AppSell.pricePhoto;
    final photo = SizedBox(
      width: high * AppSell.photoPart,
      height: high,
      child: RepairPhonePhoto(
        model['image']?.toString(),
        plate: AppSell.deviceTileR,
      ),
    );
    final lead = Text(
      'Your selling price',
      style: AppSell.priceWords(text, quiet),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!roomy) lead,
        // Whole on its one line, also in large text.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(inr(price), maxLines: 1, style: AppSell.price(text)),
        ),
        const SizedBox(height: AppSell.priceNameTop),
        Text('${model['display_name']}', style: AppSell.priceName(text)),
        Text('${variant['name']}', style: AppSell.priceWords(text, quiet)),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(AppSell.pricePad),
      decoration: BoxDecoration(
        gradient: AppSell.priceGround(context.colors),
        borderRadius: AppSell.priceR,
      ),
      child: roomy
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: lead),
                    const SizedBox(width: AppSell.priceGap),
                    photo,
                  ],
                ),
                words,
              ],
            )
          : Row(
              children: [
                Expanded(child: words),
                const SizedBox(width: AppSell.priceGap),
                photo,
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
    final text = context.text;
    final after = productPrice - credit;

    return RepairCard(
      radius: AppSell.cardR,
      padding: AppSell.effectPad,
      child: Row(
        children: [
          Container(
            width: AppSell.effectTile.width,
            height: AppSell.effectTile.height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: AppSell.photoGround(context.colors),
              borderRadius: AppSell.deviceTileR,
            ),
            child: SizedBox(
              height: AppSell.effectPhoto,
              child: RepairPhonePhoto(productImage),
            ),
          ),
          const SizedBox(width: AppSell.effectGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$productName after exchange',
                  style: AppSell.effectName(text),
                ),
                const SizedBox(height: AppSell.effectLineTop),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s4,
                  children: [
                    Text(inr(productPrice), style: AppSell.effectWas(text)),
                    Text(
                      inr(after < 0 ? 0 : after),
                      style: AppSell.effectNow(text),
                    ),
                    Container(
                      padding: AppSell.effectPill,
                      decoration: BoxDecoration(
                        color: context.market.fill,
                        borderRadius: AppRadius.chipR,
                      ),
                      child: Text(
                        '\u2212${inr(credit)}',
                        style: AppSell.effectWords(text, context.market.onFill),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "How we got here", and the way to put it away.
class SellQuoteHeading extends StatelessWidget {
  final bool open;
  final VoidCallback onToggle;

  const SellQuoteHeading({
    super.key,
    required this.open,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text('How we got here', style: AppSell.section(context.text)),
        ),
      ),
      const SizedBox(width: AppSell.gap),
      Semantics(
        expanded: open,
        child: AppPressable(
          onTap: () {
            AppHaptics.tap();
            onToggle();
          },
          semanticLabel: open ? 'Hide' : 'Show',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(open ? 'Hide' : 'Show', style: AppSell.toggle(context.text)),
              const SizedBox(width: AppSell.toggleGap),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: AppMotion.of(context, AppMotion.standard),
                child: AppIcon(
                  AppGlyph.chevronDown,
                  size: AppSell.toggleIcon,
                  color: AppMarket.ink(context.text),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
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
/// in the card over it.
/// ─────────────────────────────────────────────────────────────────────────────
class SellQuoteDeductionsCard extends StatelessWidget {
  final QuoteBreakdown breakdown;

  const SellQuoteDeductionsCard({super.key, required this.breakdown});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final rule = Divider(height: AppSize.hairline, color: context.market.rule);

    return RepairCard(
      radius: AppSell.cardR,
      child: ClipRRect(
        borderRadius: AppSell.cardR,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSell.workSide),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Line(
                    breakdown.baseLabel,
                    inr(breakdown.base),
                    AppMarket.ink(text),
                  ),
                  for (final l in breakdown.lines) ...[
                    rule,
                    _Line(
                      l.reason,
                      // The sign is spelled out, so a bonus and a deduction are
                      // told apart by a character and not only by a colour.
                      '${l.isBonus ? '+' : '\u2212'}${inr(l.amount.abs())}',
                      l.isBonus ? colors.success : colors.danger,
                    ),
                  ],
                ],
              ),
            ),
            Container(
              constraints: const BoxConstraints(minHeight: AppSell.workTotal),
              color: AppSell.pale(colors),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSell.workSide,
                vertical: AppSpacing.s12,
              ),
              alignment: Alignment.center,
              child: SizedBox(
                width: double.infinity,
                child: MergeSemantics(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('You get', style: AppSell.workName(text)),
                      Text(inr(breakdown.total), style: AppSell.total(text)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A reason, and what it does to the price.
class _Line extends StatelessWidget {
  final String reason;
  final String amount;
  final Color ink;

  const _Line(this.reason, this.amount, this.ink);

  @override
  Widget build(BuildContext context) {
    final why = Text(reason, style: AppSell.work(context.text));
    final much = Text(
      amount,
      maxLines: 1,
      style: AppSell.workAmount(context.text, ink),
    );
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSell.workLine),
        padding: const EdgeInsets.symmetric(vertical: AppSell.workPad),
        child: _roomy(context)
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [why, much],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: why),
                  const SizedBox(width: AppSell.workGap),
                  much,
                ],
              ),
      ),
    );
  }
}

/// What still has to happen before the money comes.
class SellQuoteNotes extends StatelessWidget {
  const SellQuoteNotes({super.key});

  static const _notes = [
    (
      AppGlyph.shield,
      'The final price is confirmed after a quick check at pickup.',
    ),
    (AppGlyph.user, 'Remove your iCloud or Google account before pickup.'),
  ];

  @override
  Widget build(BuildContext context) {
    final style = AppSell.note(context.text);
    final line = AppMarket.line(style, MediaQuery.textScalerOf(context));
    return RepairCard(
      radius: AppSell.cardR,
      padding: AppSell.notesPad,
      child: Column(
        spacing: AppSell.notesGap,
        children: [
          for (final (glyph, words) in _notes)
            MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    // In the middle of the first line.
                    height: line > AppSell.notesIcon ? line : AppSell.notesIcon,
                    child: AppIcon(
                      glyph,
                      size: AppSell.notesIcon,
                      color: context.market.mark,
                    ),
                  ),
                  const SizedBox(width: AppSell.notesIconGap),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) => SizedBox(
                        // Lines of about the same length.
                        width: evenWidth(
                          context,
                          words,
                          style,
                          width: box.maxWidth,
                        ).ceilToDouble().clamp(0, box.maxWidth),
                        child: Text(words, style: style),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
