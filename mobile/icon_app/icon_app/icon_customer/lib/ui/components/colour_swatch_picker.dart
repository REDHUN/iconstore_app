import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_pressable.dart';
import 'fit_labels.dart';
import 'tile_picture.dart';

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

  /// The phone in this colour, and whether its background is transparent.
  final String? photo;
  final bool cutout;

  const ProductColour({
    required this.name,
    this.id,
    this.hex,
    this.available = true,
    this.photo,
    this.cutout = false,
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
/// The colours on a product page: a photo of the phone in each, in one row that
/// slides, or round swatches with their names where the shop has no photos.
///
/// One photo is enough to make the whole row photos. A colour still without one
/// has its swatch in a tile of the same size, so that nothing is left out and
/// the row stays straight. The photos carry no names; the page writes the
/// chosen one beside its heading.
///
/// The chosen one wears a ring rather than a tick, because a tick over a dark
/// swatch is invisible and over a light one it is ugly. An unavailable colour
/// keeps its place rather than vanishing, which would leave a shopper wondering
/// whether they imagined it: it is dark, with "Out of stock" across it. It can
/// still be tapped: what happens then is the page's business.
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
    if (colours.any((c) => c.photo != null)) {
      return _PhotoRow(
        colours: colours,
        selectedIndex: selectedIndex,
        onChanged: onChanged,
      );
    }
    // No narrower than the longest word in any name: "Natural Titanium" takes
    // two lines, and no word is ever broken.
    final name = context.text.caption.copyWith(fontWeight: FontWeight.w600);
    final scaler = MediaQuery.textScalerOf(context);
    var word = 0.0;
    for (final colour in colours) {
      for (final part in colour.name.split(' ')) {
        word = math.max(
          word,
          labelWidth(context, part, name, scaler).ceilToDouble(),
        );
      }
    }

    return Wrap(
      spacing: AppSpacing.s24,
      runSpacing: AppSpacing.s16,
      children: [
        for (var i = 0; i < colours.length; i++)
          SizedBox(
            width: math.max(word, AppProduct.colourRing),
            child: _Pick(
              colour: colours[i],
              selected: i == selectedIndex,
              onTap: () => onChanged(i),
              child: _Swatch(colour: colours[i], selected: i == selectedIndex),
            ),
          ),
      ],
    );
  }
}

/// The photos, in one row from edge to edge of the screen. The chosen one is
/// brought into sight, also when it was chosen by something else than a tap.
class _PhotoRow extends StatefulWidget {
  final List<ProductColour> colours;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const _PhotoRow({
    required this.colours,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  State<_PhotoRow> createState() => _PhotoRowState();
}

class _PhotoRowState extends State<_PhotoRow> {
  final ScrollController _row = ScrollController();

  @override
  void initState() {
    super.initState();
    _reveal(moving: false);
  }

  @override
  void didUpdateWidget(covariant _PhotoRow old) {
    super.didUpdateWidget(old);
    if (old.selectedIndex != widget.selectedIndex) _reveal(moving: true);
  }

  @override
  void dispose() {
    _row.dispose();
    super.dispose();
  }

  void _reveal({required bool moving}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_row.hasClients || widget.selectedIndex < 0) return;
      final position = _row.position;
      // Just far enough to see the whole tile and a piece of its neighbour.
      final width = AppProduct.colourPhoto.width;
      final last = widget.selectedIndex * (width + AppProduct.colourPhotoGap);
      final first =
          last + width + AppSpacing.page * 3 - position.viewportDimension;
      final to = math
          .max(first, math.min(position.pixels, last))
          .clamp(position.minScrollExtent, position.maxScrollExtent);
      if (to == position.pixels) return;
      if (!moving || context.reducedMotion) {
        _row.jumpTo(to);
      } else {
        _row.animateTo(
          to,
          duration: AppMotion.standard,
          curve: AppMotion.curveMove,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: AppProduct.colourPhoto.height,
    child: OverflowBox(
      // As wide as the screen also when the tiles are not, or they would stand
      // in the middle of it.
      minWidth: MediaQuery.sizeOf(context).width,
      maxWidth: MediaQuery.sizeOf(context).width,
      child: SingleChildScrollView(
        controller: _row,
        scrollDirection: Axis.horizontal,
        padding: AppSpacing.pageH,
        child: Row(
          spacing: AppProduct.colourPhotoGap,
          children: [
            for (final (i, colour) in widget.colours.indexed)
              SizedBox.fromSize(
                size: AppProduct.colourPhoto,
                child: _Pick(
                  colour: colour,
                  selected: i == widget.selectedIndex,
                  onTap: () => widget.onChanged(i),
                  child: _PhotoTile(
                    colour: colour,
                    selected: i == widget.selectedIndex,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// One colour to tap, and what a screen reader says of it.
class _Pick extends StatelessWidget {
  final ProductColour colour;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  const _Pick({
    required this.colour,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: AppPressable(
      onTap: onTap,
      semanticLabel: [
        colour.name,
        if (!colour.available) 'out of stock',
      ].join(', '),
      child: child,
    ),
  );
}

/// A round swatch in its ring, with its name under it.
class _Swatch extends StatelessWidget {
  final ProductColour colour;
  final bool selected;

  const _Swatch({required this.colour, required this.selected});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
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
          child: _Disc(colour),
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
        if (!colour.available)
          Text(
            _outOfStock,
            textAlign: TextAlign.center,
            style: context.text.caption.copyWith(color: colors.danger),
          ),
      ],
    );
  }
}

const _outOfStock = 'Out of stock';

/// The phone in one colour, on a small tile.
///
/// A cut-out stands on a pale shade of its own colour. Any other photo brings a background with
/// it, nearly always white, and is given white to belong to. Until the photo is
/// there, and when it will not load, the colour itself is.
class _PhotoTile extends StatelessWidget {
  final ProductColour colour;
  final bool selected;

  const _PhotoTile({required this.colour, required this.selected});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final photo = colour.photo;
    final pale = photo == null || colour.cutout;
    final disc = Center(child: _Disc(colour, struck: false));
    // A cut-out has clear room round the phone, so it can be drawn larger than
    // the tile is wide.
    final zoom = colour.cutout ? AppProduct.colourPhotoZoom : 1.0;
    final ground = AppProduct.colourTile(colour.fill(colors), colors);

    return AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.standard),
      curve: AppMotion.curve,
      decoration: BoxDecoration(
        color: pale ? ground : colors.surface,
        borderRadius: AppRadius.buttonR,
        border: Border.all(
          color: selected
              ? colors.accentSoft
              : pale
              ? ground
              : colors.border,
          width: AppProduct.ring,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s4),
            child: photo == null
                ? disc
                : Transform.scale(
                    scale: zoom,
                    child: TilePicture(
                      photo,
                      placeholder: disc,
                      fallback: disc,
                    ),
                  ),
          ),
          if (!colour.available) const _OutOfStock(),
        ],
      ),
    );
  }
}

/// Laid over the photo of a colour that is out of stock: dark, with the words on
/// a pale band from side to side.
class _OutOfStock extends StatelessWidget {
  const _OutOfStock();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.textPrimary.withValues(alpha: AppProduct.soldOutShade),
        borderRadius:
            AppRadius.buttonR - BorderRadius.circular(AppProduct.ring),
      ),
      child: Center(
        child: Container(
          width: double.infinity,
          color: colors.surface.withValues(alpha: AppProduct.soldOutBand),
          padding: const EdgeInsets.all(AppSpacing.s4),
          // One line at any text size: the tile does not grow, and a screen
          // reader says it as well.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _outOfStock,
              style: context.text.caption.copyWith(color: colors.danger),
            ),
          ),
        ),
      ),
    );
  }
}

/// The colour itself, as a circle.
class _Disc extends StatelessWidget {
  final ProductColour colour;

  /// Whether one that is out of stock is faded, with a line through it. Not on a
  /// tile, which says so itself.
  final bool struck;

  const _Disc(this.colour, {this.struck = true});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final full = colour.fill(colors);
    final whole = colour.available || !struck;
    final fill = whole
        ? full
        : Color.lerp(colors.surface, full, AppProduct.soldOutStrength)!;

    return SizedBox.square(
      dimension: AppProduct.colour,
      child: CustomPaint(
        foregroundPainter: whole
            ? null
            // The line is a neutral, not the danger red: nothing has gone
            // wrong, and a row with four red marks on it reads as a page of
            // errors rather than a page of choices.
            : _SlashPainter(
                fill.computeLuminance() < 0.4
                    ? colors.surface
                    : colors.textSecondary,
              ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppProduct.finish(fill),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppProduct.finishEdge(fill),
              width: AppSize.hairline,
            ),
          ),
        ),
      ),
    );
  }
}

/// The diagonal line across a colour that is sold out: corner to corner inside
/// the circle. One thin line, light on a dark colour and dark on a light one.
class _SlashPainter extends CustomPainter {
  final Color ink;
  const _SlashPainter(this.ink);

  @override
  void paint(Canvas canvas, Size size) {
    final inset = size.width * (1 - math.sqrt1_2) / 2;
    canvas.drawLine(
      Offset(inset, size.height - inset),
      Offset(size.width - inset, inset),
      Paint()
        ..color = ink
        ..strokeWidth = AppProduct.slash,
    );
  }

  @override
  bool shouldRepaint(_SlashPainter old) => old.ink != ink;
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
