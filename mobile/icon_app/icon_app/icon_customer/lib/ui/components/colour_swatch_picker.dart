import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_pressable.dart';
import 'fit_labels.dart';

/// One colour a phone is sold in, as the catalogue sends it.
///
/// [hex] is the only colour in the whole app that does not come from the theme,
/// and it is allowed because it is **data**: "iPhone Pink" is a fact about the
/// product, not a styling decision. The server may send none, in which case the
/// swatch is drawn neutral rather than dropped — the count a shopper sees stays
/// truthful either way.
class ProductColour {
  final int? id;
  final String name;
  final String? hex;
  final bool available;

  const ProductColour({
    required this.name,
    this.id,
    this.hex,
    this.available = true,
  });

  /// From one entry of the card payload's `colors` list.
  factory ProductColour.fromJson(Map<String, dynamic> json) => ProductColour(
    id: json['id'] as int?,
    name: '${json['name'] ?? ''}',
    hex: json['color'] as String?,
    available: json['in_stock'] as bool? ?? true,
  );

  /// The fill to paint, falling back to a neutral when the catalogue has no
  /// hex for this value.
  Color fill(AppColors colors) =>
      AppPalette.fromHex(hex, colors.surfaceSelected);
}

/// ─────────────────────────────────────────────────────────────────────────────
/// The round colour swatches on a product page, each with its name under it.
///
/// The chosen one wears a ring rather than a tick, because a tick over a dark
/// swatch is invisible and over a light one it is ugly. An unavailable colour
/// keeps its place, with a line through it, rather than vanishing, which would
/// leave a shopper wondering whether they imagined it. It can still be tapped:
/// what happens then is the page's business.
/// ─────────────────────────────────────────────────────────────────────────────
class ColourSwatchPicker extends StatelessWidget {
  final List<ProductColour> colours;

  /// Which one wears the ring. Below zero, none does.
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const ColourSwatchPicker({
    super.key,
    required this.colours,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (colours.isEmpty) return const SizedBox.shrink();
    // As wide as the ring, or as the longest word in any name: "Natural
    // Titanium" takes two lines, and no word is ever broken.
    final name = context.text.caption.copyWith(fontWeight: FontWeight.w600);
    final scaler = MediaQuery.textScalerOf(context);
    var width = AppProduct.colourRing;
    for (final colour in colours) {
      for (final word in colour.name.split(' ')) {
        width = math.max(
          width,
          labelWidth(context, word, name, scaler).ceilToDouble(),
        );
      }
    }

    return Wrap(
      spacing: AppSpacing.s24,
      runSpacing: AppSpacing.s16,
      children: [
        for (var i = 0; i < colours.length; i++)
          SizedBox(
            width: width,
            child: _Swatch(
              colour: colours[i],
              selected: i == selectedIndex,
              onTap: () => onChanged(i),
            ),
          ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  final ProductColour colour;
  final bool selected;
  final VoidCallback onTap;

  const _Swatch({
    required this.colour,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      selected: selected,
      child: AppPressable(
        onTap: onTap,
        semanticLabel: [
          colour.name,
          if (!colour.available) 'sold out',
        ].join(', '),
        child: Column(
          children: [
            AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.standard),
              curve: AppMotion.curve,
              height: AppProduct.colourRing,
              width: AppProduct.colourRing,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? colors.accentSoft : AppPalette.transparent,
                  width: AppProduct.ring,
                ),
              ),
              child: SizedBox.square(
                dimension: AppProduct.colour,
                child: CustomPaint(
                  foregroundPainter: colour.available
                      ? null
                      // The line is a neutral, not the danger red: nothing has
                      // gone wrong, and a row with four red marks on it reads
                      // as a page of errors rather than a page of choices.
                      : _SlashPainter(colors.textSecondary, colors.surface),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colour.fill(colors),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colors.borderStrong,
                        width: AppSize.hairline,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              colour.name,
              textAlign: TextAlign.center,
              style: context.text.caption.copyWith(
                color: selected ? colors.textPrimary : colors.textSecondary,
                fontWeight: selected ? FontWeight.w600 : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The diagonal line across a colour that is sold out, corner to corner inside
/// the circle. It has a light edge, or it would be lost on a dark colour.
class _SlashPainter extends CustomPainter {
  final Color ink;
  final Color edge;
  const _SlashPainter(this.ink, this.edge);

  @override
  void paint(Canvas canvas, Size size) {
    final inset = size.width * (1 - math.sqrt1_2) / 2;
    final from = Offset(inset, size.height - inset);
    final to = Offset(size.width - inset, inset);
    for (final (color, width) in [
      (edge, AppProduct.slashEdge),
      (ink, AppProduct.slash),
    ]) {
      canvas.drawLine(
        from,
        to,
        Paint()
          ..color = color
          ..strokeWidth = width,
      );
    }
  }

  @override
  bool shouldRepaint(_SlashPainter old) => old.ink != ink || old.edge != edge;
}

/// ─────────────────────────────────────────────────────────────────────────────
/// The small swatch dots on a product card: up to three, then "+2".
///
/// Drawn only when there is more than one colour. A single dot tells a shopper
/// nothing — the phone comes in the colour in the photograph — and it costs the
/// card a row it would rather give to the name.
/// ─────────────────────────────────────────────────────────────────────────────
class ColourSwatchRow extends StatelessWidget {
  final List<ProductColour> colours;

  /// How many to draw before counting the rest.
  final int max;

  /// How wide a dot is.
  final double size;

  const ColourSwatchRow({
    super.key,
    required this.colours,
    this.max = 3,
    this.size = AppSize.swatchSm,
  });

  @override
  Widget build(BuildContext context) {
    if (colours.length < 2) return const SizedBox.shrink();
    final colors = context.colors;
    final shown = colours.take(max).toList();
    final extra = colours.length - shown.length;

    return Semantics(
      label: 'Available in ${colours.length} colours',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.s4 + 2,
          children: [
            for (final colour in shown)
              Container(
                height: size,
                width: size,
                decoration: BoxDecoration(
                  color: colour.fill(colors),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.borderStrong,
                    width: AppSize.hairline,
                  ),
                ),
              ),
            if (extra > 0)
              Text(
                '+$extra',
                style: context.text.caption.copyWith(
                  color: colors.textTertiary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
