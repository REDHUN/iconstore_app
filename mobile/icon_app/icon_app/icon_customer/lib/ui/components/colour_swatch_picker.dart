import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_pressable.dart';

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
/// The round colour swatches on a product page.
///
/// 40 px each, inside a 48 px target, laid out in a row that wraps. The chosen
/// one wears a ring rather than a tick, because a tick over a dark swatch is
/// invisible and over a light one it is ugly. An unavailable colour keeps its
/// place — dimmed, with a rule through it — rather than vanishing, which would
/// leave a shopper wondering whether they imagined it.
///
/// The name under the row is the only place a colour is named, so it stays
/// even though the other attributes read their value off the chosen tile.
/// ─────────────────────────────────────────────────────────────────────────────
class ColourSwatchPicker extends StatelessWidget {
  final List<ProductColour> colours;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final bool showSelectedLabel;

  const ColourSwatchPicker({
    super.key,
    required this.colours,
    required this.selectedIndex,
    required this.onChanged,
    this.showSelectedLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    if (colours.isEmpty) return const SizedBox.shrink();
    final colors = context.colors;
    final selected = selectedIndex.clamp(0, colours.length - 1);
    final chosen = colours[selected];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          // The gap is small because each swatch already carries 4 px of
          // target around it on every side: 4 + 4 + 4 reads as the 12 the
          // design asks for.
          spacing: AppSpacing.s4,
          runSpacing: AppSpacing.s4,
          children: [
            for (var i = 0; i < colours.length; i++)
              _Swatch(
                colour: colours[i],
                selected: i == selected,
                onTap: colours[i].available ? () => onChanged(i) : null,
              ),
          ],
        ),
        if (showSelectedLabel) ...[
          const SizedBox(height: AppSpacing.s8),
          Padding(
            // Lines the name up with the first swatch rather than with the edge
            // of its target.
            padding: const EdgeInsets.only(left: AppSpacing.s4),
            child: Text(
              chosen.available ? chosen.name : '${chosen.name} · Sold out',
              style: context.text.bodySmall.copyWith(
                color: chosen.available ? colors.textSecondary : colors.danger,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  final ProductColour colour;
  final bool selected;
  final VoidCallback? onTap;

  const _Swatch({required this.colour, required this.selected, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppPressable(
      onTap: onTap,
      semanticLabel: [
        colour.name,
        if (!colour.available) 'out of stock',
      ].join(', '),
      isButton: false,
      // A fixed box, not a Center: a Center takes whatever width it is
      // offered, and inside the Wrap that was the full row — which put every
      // swatch on a line of its own, centred, instead of side by side. The box
      // is the 48 px target; the swatch inside it stays 40.
      child: SizedBox(
        height: AppSize.minTap,
        width: AppSize.minTap,
        child: Center(
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.standard),
            curve: AppMotion.curve,
            height: AppSize.swatch,
            width: AppSize.swatch,
            padding: EdgeInsets.all(selected ? 3 : 0),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? colors.actionPrimary : AppPalette.transparent,
                width: selected ? 2 : 0,
              ),
            ),
            child: Stack(
              children: [
                // Dimmed rather than greyed out: the colour is still the fact
                // the shopper is reading, and a sold-out swatch that has lost
                // its colour cannot be recognised as the one they wanted.
                Opacity(
                  opacity: colour.available ? 1 : 0.4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colour.fill(colors),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colors.borderStrong,
                        width: AppSize.hairline,
                      ),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
                if (!colour.available)
                  Positioned.fill(
                    child: CustomPaint(
                      // The rule is a neutral, not the danger red: nothing has
                      // gone wrong, and a card with four red marks on it reads
                      // as a page of errors rather than a page of choices. The
                      // one red left is the word under the row.
                      painter: _SlashPainter(colors.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The diagonal rule across an unavailable swatch, corner to corner inside
/// the circle rather than edge to edge, so it reads as crossing the colour
/// instead of cutting the ring.
class _SlashPainter extends CustomPainter {
  final Color color;
  const _SlashPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const inset = 6.0;
    canvas.drawLine(
      Offset(inset, size.height - inset),
      Offset(size.width - inset, inset),
      paint,
    );
  }

  @override
  bool shouldRepaint(_SlashPainter old) => old.color != color;
}

/// ─────────────────────────────────────────────────────────────────────────────
/// The small swatch dots on a product card: 20 px, up to three, then "+2".
///
/// Drawn only when there is more than one colour. A single dot tells a shopper
/// nothing — the phone comes in the colour in the photograph — and it costs the
/// card a row it would rather give to the name.
/// ─────────────────────────────────────────────────────────────────────────────
class ColourSwatchRow extends StatelessWidget {
  final List<ProductColour> colours;

  /// How many to draw before counting the rest.
  final int max;

  const ColourSwatchRow({super.key, required this.colours, this.max = 3});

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
          children: [
            for (final colour in shown) ...[
              Container(
                height: AppSize.swatchSm,
                width: AppSize.swatchSm,
                decoration: BoxDecoration(
                  color: colour.fill(colors),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.borderStrong,
                    width: AppSize.hairline,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s4 + 2),
            ],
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
