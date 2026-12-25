import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/product_condition.dart';
import '../../core/product_price.dart';
import '../../theme/theme.dart';
import 'app_glyph.dart';
import 'app_surface.dart';
import 'colour_swatch_picker.dart';
import 'condition_line.dart';
import 'fit_labels.dart';
import 'heart_button.dart';
import 'price_block.dart';
import 'tinted_photo.dart';
import 'soft_glow.dart';
import 'tile_picture.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The home page's dress for a [ProductCard]: the photo on a panel in its
/// brand's tint with a soft light behind it, and the words straight on the page.
///
/// One of these dresses a whole shelf. It is worked out from every phone on the
/// shelf, because the cards beside each other have to keep their prices on one
/// line: if one name needs two lines, they all leave room for two, and if no
/// phone has a colour to name, none of them leaves a gap for it.
/// ─────────────────────────────────────────────────────────────────────────────
@immutable
class ProductCardTint {
  final double width;
  final int nameLines;
  final bool detail;

  const ProductCardTint._({
    required this.width,
    required this.nameLines,
    required this.detail,
  });

  /// The dress for [products] on cards [width] wide. A phone whose brand has no
  /// tint, or whose server does not send one, gets the plain pale panel.
  factory ProductCardTint.of(
    BuildContext context,
    Iterable<Map<String, dynamic>> products, {
    required double width,
  }) {
    return ProductCardTint._(
      width: width,
      nameLines: products.fold(
        1,
        (most, p) => math.max(
          most,
          linesOf(
            context,
            displayName(p['name']),
            context.text.productName,
            width: width,
            // Large type gets a third line, or "iPhone 17 Pro" loses its "Pro".
            max: ProductCard.stacksPrice(context) ? 3 : 2,
          ),
        ),
      ),
      detail: products.any((p) => ProductCard._detailOf(p) != null),
    );
  }

  /// How tall the card is, photo and words, at the text size in [context].
  double heightOf(BuildContext context) {
    return width / AppHome.panelAspect +
        AppSpacing.s12 +
        _wordsHeightOf(context) +
        AppSpacing.s4 +
        priceHeightOf(context);
  }

  /// Rounded up line by line, because type is laid out on whole pixels.
  double _wordsHeightOf(BuildContext context) =>
      _lineOf(context, context.text.productName).ceilToDouble() * nameLines +
      (detail ? _lineOf(context, context.text.caption).ceilToDouble() : 0);

  static double priceHeightOf(BuildContext context) =>
      _lineOf(context, context.text.priceSmall) +
      (ProductCard.stacksPrice(context)
          ? AppSpacing.s4 + _lineOf(context, context.text.priceWas)
          : 0);

  static double _lineOf(BuildContext context, TextStyle style) =>
      MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
}

/// ─────────────────────────────────────────────────────────────────────────────
/// The flash sale's dress for a [ProductCard]: a white card on the navy block,
/// with the photo on a colour that runs to its edges, and the saving spelled
/// out under the price.
///
/// Worked out from every phone in the sale, like [ProductCardTint], so that the
/// prices of two cards beside each other are on one line.
/// ─────────────────────────────────────────────────────────────────────────────
@immutable
class ProductCardSale {
  final double width;
  final int nameLines;

  const ProductCardSale._({required this.width, required this.nameLines});

  factory ProductCardSale.of(
    BuildContext context,
    Iterable<Map<String, dynamic>> products, {
    required double width,
  }) => ProductCardSale._(
    width: width,
    nameLines: products.fold(
      1,
      (most, p) => math.max(
        most,
        linesOf(
          context,
          displayName(p['name']),
          AppHome.saleName(context.text),
          width: width - AppSpacing.s12 * 2,
          max: ProductCard.stacksPrice(context) ? 3 : 2,
        ),
      ),
    ),
  );

  /// How tall the card is, photo and words, at the text size in [context].
  double heightOf(BuildContext context) =>
      width / AppHome.salePhotoAspect +
      AppSpacing.s12 +
      _nameHeightOf(context) +
      AppSpacing.s8 +
      _priceHeightOf(context) +
      AppSpacing.s4 +
      _lastRowHeightOf(context) +
      AppSpacing.s12;

  /// Rounded up line by line, because type is laid out on whole pixels.
  double _nameHeightOf(BuildContext context) =>
      ProductCardTint._lineOf(
        context,
        AppHome.saleName(context.text),
      ).ceilToDouble() *
      nameLines;

  static double _priceHeightOf(BuildContext context) =>
      ProductCardTint._lineOf(context, AppHome.salePrice(context.text)) +
      (ProductCard.stacksPrice(context)
          ? AppSpacing.s4 +
                ProductCardTint._lineOf(context, context.text.priceWas)
          : 0);

  static double _lastRowHeightOf(BuildContext context) =>
      ProductCardTint._lineOf(context, context.text.label).ceilToDouble();
}

/// ─────────────────────────────────────────────────────────────────────────────
/// One phone, as every grid, rail and shelf in the app shows it.
///
/// It answers the questions the design exists to answer, in the order a shopper
/// asks them: **which phone** (the photograph, given most of the card, with the
/// discount called out in its corner), **what is it called**, **what condition**
/// (a chip, colour-coded), **what price**, and then whatever the card can add —
/// a rating, or the colours it comes in.
///
/// The name leads the block under the photo and the condition follows it. A
/// condition read before the name made every card in a grid open with the same
/// three or four words, and a shopper scanning for a phone had to read past
/// them on each one.
///
/// There is no storage line. A card that said "128 GB" alongside a "From" price
/// was promising a storage size at a price that belonged to a different one.
///
/// Prices stay bottom-aligned down a row, whatever the names above them do: the
/// name block is allowed to take the slack, so a two-line name on one card and
/// a one-line name on its neighbour still put the two prices on the same line.
/// That is what the [Spacer] is for, and why the card wants a fixed height from
/// its grid.
///
/// The card taps as a whole to the product page. The heart sits above it, in
/// its own 48 dp target, so saving never opens anything.
/// ─────────────────────────────────────────────────────────────────────────────
class ProductCard extends StatelessWidget {
  /// The `/shop/products` or `/home` card payload. Nothing is hard-coded: a
  /// field the server did not send is a row the card does not draw.
  final Map<String, dynamic> product;

  final VoidCallback? onTap;

  final bool saved;
  final ValueChanged<bool>? onSavedChanged;

  /// Replaces "Notify me" on an out-of-stock card, when the caller has
  /// something better to offer.
  final VoidCallback? onNotifyMe;

  /// How tall the photograph is relative to its width.
  final double imageAspectRatio;

  /// The home page's tinted look. Null, everywhere else, is the white card.
  final ProductCardTint? tint;

  /// The look inside the flash sale's navy block.
  final ProductCardSale? sale;

  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.saved = false,
    this.onSavedChanged,
    this.onNotifyMe,
    this.imageAspectRatio = 1,
    this.tint,
    this.sale,
  }) : assert(tint == null || sale == null, 'A card wears one look.');

  /// The height of everything below the photograph, at the text scale in
  /// [context].
  ///
  /// Exact rather than estimated: every block under the photo reserves a fixed
  /// number of lines (see [_Lines]), so this is the same arithmetic the card
  /// performs on itself. The old card could only guess at this and deliberately
  /// over-counted; here there is nothing to guess.
  /// Whether the MRP goes under the price rather than beside it.
  ///
  /// Beside it is the design, and it fits a 160 dp tile at the default text
  /// size. Turned up, the price alone is wider than the share of the row it
  /// can be given, and the card answered by truncating the one figure the
  /// shopper came for — "₹17,9…". Past 1.15x the two stack instead, which
  /// costs a line of height the photograph can give back.
  static bool stacksPrice(BuildContext context) {
    final size = context.text.price.fontSize!;
    return MediaQuery.textScalerOf(context).scale(size) > size * 1.15;
  }

  static double textBlockHeight(BuildContext context) {
    final text = context.text;
    final scaler = MediaQuery.textScalerOf(context);
    double lineOf(TextStyle s) => scaler.scale(s.fontSize!) * (s.height ?? 1.2);

    return AppSpacing.s8 + // the gap under the photograph
        lineOf(text.productName) * 2 + // the name, always two lines
        AppSpacing.s4 +
        2 +
        ConditionLine.chipHeightOf(context) + // the condition chip
        AppSpacing.s8 +
        // The price and the MRP it is struck from, side by side — or stacked,
        // and a line taller, once the type is too big for one line to hold
        // both. [stacksPrice] is the same question the card asks itself.
        lineOf(text.price) +
        (stacksPrice(context) ? AppSpacing.s4 + lineOf(text.priceWas) : 0) +
        AppSpacing.s8 +
        // The last row is a rating or the colour dots, whichever the payload
        // can fill. It is reserved either way, so a card with neither keeps
        // the row's shape and its neighbour's price stays level.
        AppSize.swatchSm;
  }

  /// The height a card [width] wide needs, photograph included.
  ///
  /// A grid or a rail gives its tiles a fixed main-axis extent; this is the
  /// figure to give. Because the photograph is an [AspectRatio] inside a
  /// [Flexible], a tile given less than this shrinks the photo rather than
  /// overflowing — which is survivable, but means two cards in a row no longer
  /// show their phones at the same size.
  static double extentFor(
    BuildContext context,
    double width, {
    double aspectRatio = 1,
  }) {
    final photo = (width - AppSpacing.s8 * 2) / aspectRatio;
    return AppSpacing.s8 * 2 + photo + textBlockHeight(context);
  }

  num get _price => sellingPriceOf(product);
  num? get _mrp => mrpOf(product);

  bool get _inStock => product['in_stock'] as bool? ?? true;

  /// More than one variant means the variants are not all one price, so the
  /// figure on the card is a floor rather than the price.
  bool get _priceVaries => ((product['variant_count'] ?? 1) as num) > 1;

  /// The rating the catalogue reports, when it reports one at all. A card
  /// does not invent a score, and 0 is "not rated", not "rated zero".
  double? get _rating {
    final raw = product['rating'];
    final value = raw is num ? raw.toDouble() : double.tryParse('${raw ?? ''}');
    if (value == null || value <= 0) return null;
    return value.clamp(0, 5).toDouble();
  }

  int get _savingPct {
    final sent = (product['saving_pct'] as num?)?.round() ?? 0;
    if (sent > 0) return sent;
    final mrp = _mrp;
    if (mrp == null) return 0;
    return (((mrp - _price) / mrp) * 100).round();
  }

  List<ProductColour> get _colours => _coloursOf(product);

  static List<ProductColour> _coloursOf(Map<String, dynamic> product) {
    final raw = product['colors'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((m) => ProductColour.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  /// The small line under the name on a tinted card: the phone's colour, or how
  /// many it comes in. Null when the server names none.
  static String? _detailOf(Map<String, dynamic> product) {
    final colours = _coloursOf(product);
    if (colours.length > 1) return '${colours.length} colours';
    final name = colours.isEmpty ? '' : colours.single.name.trim();
    return name.isEmpty ? null : name;
  }

  static double _priceRowHeight(BuildContext context) {
    final text = context.text;
    final scaler = MediaQuery.textScalerOf(context);
    double lineOf(TextStyle s) => scaler.scale(s.fontSize!) * (s.height ?? 1.2);
    return lineOf(text.price) +
        (stacksPrice(context) ? AppSpacing.s4 + lineOf(text.priceWas) : 0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final name = displayName(product['name']);
    final colours = _colours;
    // A rating is the stronger of the two: it says whether the phone is any
    // good, where the dots only say it comes in lilac. The card shows the
    // colours when there is no score to show.
    final rating = _rating;

    final tint = this.tint;
    final sale = this.sale;
    final card = sale != null
        ? _onSale(context, sale, name)
        : tint != null
        ? _tinted(context, tint, name)
        : AppCard(
            padding: const EdgeInsets.all(AppSpacing.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The photograph takes every pixel the words do not, and gives them
                // back when the words need more — at 1.3x text it shrinks rather
                // than pushing the price off the bottom of the tile. Everything
                // below it reserves a fixed number of lines, so the blocks under the
                // photo are the same height on every card in a row and the prices
                // land on one line.
                Flexible(
                  child: AspectRatio(
                    aspectRatio: imageAspectRatio,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: AppImagePanel(
                            url: product['image'] as String?,
                            aspectRatio: imageAspectRatio,
                            bordered: false,
                            radius: AppRadius.small,
                          ),
                        ),
                        if (!_inStock)
                          Positioned(
                            left: 0,
                            top: 0,
                            child: _Tag(
                              label: 'Sold out',
                              background: colors.surfaceSelected,
                              // textTertiary, not textDisabled: "Sold out" is the
                              // one word on this card that decides whether the tap
                              // is worth making, and grey40 on silver10 is 3.1:1.
                              // The tag is not a disabled control, it is a fact.
                              foreground: colors.textTertiary,
                            ),
                          )
                        // The discount, in the corner of the photograph rather than
                        // beside the price. It is the reason the card is worth a
                        // tap, so it belongs where the eye already is; and a phone
                        // that cannot be bought has no discount worth announcing,
                        // which is why "Sold out" takes the corner instead.
                        else if (_savingPct > 0)
                          Positioned(
                            left: 0,
                            top: 0,
                            child: _Tag(
                              label: '$_savingPct% Off',
                              background: colors.accentWash,
                              foreground: colors.accent,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s8),
                _Lines(
                  style: text.productName,
                  count: 2,
                  child: Text(
                    name.isEmpty ? 'Unnamed phone' : name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.productName,
                  ),
                ),
                const SizedBox(height: AppSpacing.s4 + 2),
                SizedBox(
                  height: ConditionLine.chipHeightOf(context),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConditionLine.of(product, chip: true),
                  ),
                ),
                const SizedBox(height: AppSpacing.s8),
                SizedBox(
                  height: _priceRowHeight(context),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: _inStock
                        ? PriceBlock(
                            price: _price,
                            // A "From" price carries no MRP on a card. The MRP
                            // belongs to one variant and the floor price belongs to
                            // another, so striking one through with the other says
                            // something the catalogue did not — and on a 160 dp
                            // tile "From ₹62,999 ₹79,900" does not fit a line
                            // anyway, so the card was truncating the figure the
                            // shopper came for in order to show a figure that was
                            // not strictly true.
                            mrp: _priceVaries ? null : _mrp,
                            savingPct: _savingPct,
                            from: _priceVaries,
                            stacked: stacksPrice(context),
                            // The figure is already on the photograph.
                            showPercentOff: false,
                          )
                        : _NotifyMe(onTap: onNotifyMe),
                  ),
                ),
                const SizedBox(height: AppSpacing.s8),
                // Reserved whether or not there is anything to put in it, so a card
                // with neither a rating nor a second colour keeps the row's shape
                // and its neighbour's price stays level.
                SizedBox(
                  height: AppSize.swatchSm,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: rating != null
                        ? _RatingRow(rating: rating)
                        : ColourSwatchRow(colours: colours),
                  ),
                ),
              ],
            ),
          );

    return Stack(
      children: [
        Positioned.fill(
          child: AppPressableCard(
            onTap: _inStock ? onTap : (onNotifyMe ?? onTap),
            semanticLabel: _semanticLabel(name),
            child: card,
          ),
        ),
        if (onSavedChanged != null)
          Positioned(
            top: 0,
            right: 0,
            child: HeartButton(
              saved: saved,
              itemName: name,
              onPhoto: tint == null && sale == null,
              onChanged: onSavedChanged,
            ),
          ),
      ],
    );
  }

  Widget _tinted(BuildContext context, ProductCardTint tint, String name) {
    final text = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TintedPhotoPanel(
            photo: product['image'] as String?,
            // Only a photo the server has checked is laid bare on the colour.
            bare: product['image_is_cutout'] == true,
            tint: product['card_tint'],
            light: GlowLight.fromServer(product['glow']),
            soldOut: !_inStock,
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        // As tall as the longest on the shelf, with the slack under the words:
        // a short name keeps its colour beside it, and the prices stay level.
        SizedBox(
          height: tint._wordsHeightOf(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name.isEmpty ? 'Unnamed phone' : name,
                maxLines: tint.nameLines,
                overflow: TextOverflow.ellipsis,
                style: text.productName,
              ),
              if (_detailOf(product) case final detail?)
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.caption,
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s4),
        SizedBox(
          height: ProductCardTint.priceHeightOf(context),
          child: Align(
            alignment: Alignment.topLeft,
            child: _inStock
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topLeft,
                    child: PriceBlock(
                      price: _price,
                      // As on the white card: a "From" price has no one MRP.
                      mrp: _priceVaries ? null : _mrp,
                      savingPct: _savingPct,
                      from: _priceVaries,
                      size: PriceSize.small,
                      stacked: stacksPrice(context),
                      showPercentOff: false,
                    ),
                  )
                : _NotifyMe(onTap: onNotifyMe),
          ),
        ),
      ],
    );
  }

  Widget _onSale(BuildContext context, ProductCardSale sale, String name) {
    final colors = context.colors;
    final text = context.text;
    final stacked = stacksPrice(context);

    return AppCard(
      radius: AppRadius.panel,
      bordered: false,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: TintedPhoto(
              product: product,
              soldOut: !_inStock,
              padding: AppHome.salePhoto,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: sale._nameHeightOf(context),
                  child: Text(
                    name.isEmpty ? 'Unnamed phone' : name,
                    maxLines: sale.nameLines,
                    overflow: TextOverflow.ellipsis,
                    style: AppHome.saleName(text),
                  ),
                ),
                const SizedBox(height: AppSpacing.s8),
                SizedBox(
                  height: ProductCardSale._priceHeightOf(context),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topLeft,
                    child: _inStock
                        ? PriceBlock(
                            price: _price,
                            // As on the white card: a "From" price has no one
                            // MRP.
                            mrp: _priceVaries ? null : _mrp,
                            savingPct: _savingPct,
                            from: _priceVaries,
                            size: PriceSize.sale,
                            stacked: stacked,
                            // It has the line below to itself.
                            showPercentOff: false,
                          )
                        : Text(
                            'Sold out',
                            style: text.bodySmall.copyWith(
                              color: colors.textTertiary,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                SizedBox(
                  height: ProductCardSale._lastRowHeightOf(context),
                  child: _inStock
                      ? Row(
                          children: [
                            Expanded(
                              child: _savingPct > 0
                                  ? FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        '$_savingPct% off',
                                        style: text.label.copyWith(
                                          color: colors.accent,
                                        ),
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                            const SizedBox(width: AppSpacing.s8),
                            // In large type a long row of dots would squeeze
                            // the saving until it was the smallest thing here.
                            if (!stacked || _colours.length <= 2)
                              ColourSwatchRow(
                                colours: _colours,
                                size: AppHome.saleDot,
                              ),
                          ],
                        )
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            children: [
                              const AppIcon(
                                AppGlyph.bell,
                                size: AppSize.iconTab,
                              ),
                              const SizedBox(width: AppSpacing.s8),
                              Text('Notify me', style: text.label),
                            ],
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

  /// Everything the card says, in the order it says it, as one announcement —
  /// so a screen reader gets one card rather than seven fragments.
  String _semanticLabel(String name) {
    final condition = ProductCondition.of(product);
    final label = product['phone_type_label'] ?? condition.label;
    final mrp = _mrp;
    return [
      name.isEmpty ? 'Unnamed phone' : name,
      '$label',
      if (!_inStock) 'sold out',
      if (_inStock) '${_priceVaries ? 'from ' : ''}${inr(_price)}',
      if (_inStock && !_priceVaries && mrp != null) 'was ${inr(mrp)}',
      if (_inStock && _savingPct > 0) '$_savingPct percent off',
      if (_rating case final r?) 'rated ${r.toStringAsFixed(1)} out of 5',
      if (_rating == null && _colours.length > 1)
        'in ${_colours.length} colours',
    ].join(', ');
  }
}

/// The photo of a tinted card, on its brand's colour.
///
/// A photo with a transparent background stands on the colour itself. Any other
/// brings its own white with it, and that white is given an edge and round
/// corners, so that it is a card on the panel and not a box that failed to cut
/// out.
class TintedPhotoPanel extends StatelessWidget {
  final String? photo;
  final bool bare;
  final Object? tint;
  final GlowLight? light;
  final bool soldOut;

  /// Round a bare photo. The default leaves the corner clear for the heart.
  final EdgeInsets insets;

  const TintedPhotoPanel({
    super.key,
    required this.photo,
    required this.bare,
    required this.tint,
    required this.light,
    required this.soldOut,
    this.insets = AppHome.panelPhoto,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final picture = TilePicture(
      photo,
      fallback: Center(
        child: AppIcon(
          AppGlyph.phone,
          size: AppSize.control,
          color: AppHome.halo(colors.textPrimary),
        ),
      ),
    );
    return ClipRRect(
      borderRadius: AppRadius.panelR,
      child: ColoredBox(
        color: AppPalette.fromHex(tint, colors.surfaceMuted),
        child: SoftGlow(
          light: light,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (bare || (photo ?? '').isEmpty)
                Padding(padding: insets, child: picture)
              else
                Container(
                  key: const ValueKey('photo card'),
                  margin: const EdgeInsets.all(AppSpacing.s12),
                  padding: const EdgeInsets.all(AppSpacing.s12),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: AppRadius.smallR,
                  ),
                  child: picture,
                ),
              if (soldOut)
                Positioned(
                  left: AppSpacing.s12,
                  top: AppSpacing.s12,
                  child: _Tag(
                    label: 'Sold out',
                    background: colors.surfaceSelected,
                    foreground: colors.textTertiary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reserves exactly as many lines as a block is allowed, whatever it puts in
/// them.
///
/// This is what keeps a grid level. Without it a card whose name runs to two
/// lines is taller than its neighbour's, and the two prices sit at different
/// heights down a row — the one thing a grid of products cannot forgive. The
/// height follows the platform text-size setting, so it still holds at 1.3x.
class _Lines extends StatelessWidget {
  final Widget child;

  /// The line this block is set in.
  final TextStyle style;

  /// How many lines of [style] to reserve.
  final int count;

  const _Lines({required this.child, required this.style, required this.count});

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final line = scaler.scale(style.fontSize!) * (style.height ?? 1.2);

    return SizedBox(
      height: line * count,
      child: Align(alignment: Alignment.topLeft, child: child),
    );
  }
}

/// A corner tag on the photograph: "Sold out", a discount badge.
class _Tag extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;

  const _Tag({
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.s8,
      vertical: AppSpacing.s4 / 2,
    ),
    decoration: BoxDecoration(
      color: background,
      borderRadius: AppRadius.smallR,
    ),
    child: Text(
      label,
      style: context.text.caption.copyWith(
        color: foreground,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Five stars and the score, for a card whose catalogue entry carries one.
///
/// Half a star is drawn as half a star: rounding 3.5 up to four tells the
/// shopper something the catalogue did not say. The number is beside them
/// because stars alone are read generously — four filled shapes look like a
/// recommendation whether the score is 4.0 or 3.6.
class _RatingRow extends StatelessWidget {
  final double rating;

  const _RatingRow({required this.rating});

  static const _star = 13.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final value = rating.toStringAsFixed(1);

    return Semantics(
      label: 'Rated $value out of 5',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 5; i++)
              Icon(
                rating >= i + 1
                    ? Icons.star_rounded
                    : rating >= i + 0.5
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded,
                size: _star,
                color: rating >= i + 0.5 ? colors.accent : colors.borderStrong,
              ),
            const SizedBox(width: AppSpacing.s4 + 2),
            Text(
              value,
              maxLines: 1,
              style: context.text.caption.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What an out-of-stock card offers instead of a price.
///
/// A price on a phone that cannot be bought is a disappointment waiting to
/// happen, so the card trades it for the one thing still worth doing.
class _NotifyMe extends StatelessWidget {
  final VoidCallback? onTap;
  const _NotifyMe({this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Icon(
          Icons.notifications_none_rounded,
          size: AppSize.iconSm,
          color: colors.textSecondary,
        ),
        const SizedBox(width: AppSpacing.s4 + 2),
        Flexible(
          child: Text(
            'Notify me',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.buttonSmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
