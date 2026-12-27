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
/// The dress of a [ProductCard] on the page that lists the phones of the shop: a
/// white card with a soft shadow, the phone on a pale blue panel, and its colours
/// beside its condition.
///
/// Worked out for the phones of one row, not of the whole list: a list grows while
/// it is scrolled, and one long name on the second page must not make the cards on
/// the first one higher.
/// ─────────────────────────────────────────────────────────────────────────────
@immutable
class ProductCardList {
  final double width;
  final int nameLines;

  /// The brand stands over the name.
  final bool brand;

  /// The colours stand under the condition, where they have no room beside it,
  /// and the old price under the price.
  final bool dotsUnder;
  final bool wasUnder;

  /// The size of the prices: smaller than the phone's own where one of them would
  /// not fit.
  final TextScaler prices;

  final double height;

  const ProductCardList._({
    required this.width,
    required this.nameLines,
    required this.brand,
    required this.dotsUnder,
    required this.wasUnder,
    required this.prices,
    required this.height,
  });

  static double roomIn(double width) =>
      width - (AppPhones.cardPad + AppPhones.wordsSide) * 2;

  /// The dress for [products], the ones of one row, on cards [width] wide. None is
  /// a row that is still being waited for.
  factory ProductCardList.of(
    BuildContext context,
    Iterable<Map<String, dynamic>> products, {
    required double width,
    required bool brands,
  }) {
    final text = context.text;
    final scaler = MediaQuery.textScalerOf(context);
    final room = roomIn(width);
    final cards = [for (final p in products) ProductCard(product: p)];

    final nameStyle = AppPhones.name(text);
    final size = nameStyle.fontSize!;
    final lines = cards.fold(
      1,
      (most, card) => math.max(
        most,
        linesOf(
          context,
          card._shortName,
          nameStyle,
          width: room,
          max: AppPhones.nameLines(scaler.scale(size) / size),
        ),
      ),
    );
    final brand =
        brands &&
        (cards.isEmpty || cards.any((card) => card._brand.isNotEmpty));
    final dotsUnder = cards.any((card) => !card._kindFits(context, room));

    final widths = [
      for (final card in cards)
        if (card._inStock) card._priceWidth(context, scaler),
    ];
    final widest = widths.fold(0.0, math.max);
    final priceSize = AppPhones.price(text).fontSize!;
    final prices = widest <= room
        ? scaler
        : TextScaler.linear(
            scaler.scale(priceSize) / priceSize * room / widest * 0.99,
          );
    final wasUnder = cards.any(
      (card) =>
          card._was != null &&
          card._priceWidth(context, prices) +
                  AppPhones.wasGap +
                  labelWidth(
                    context,
                    inr(card._was),
                    AppPhones.was(text),
                    scaler,
                  ) >
              room,
    );

    final kind = AppMarket.line(AppPhones.kind(text), scaler);
    return ProductCardList._(
      width: width,
      nameLines: lines,
      brand: brand,
      dotsUnder: dotsUnder,
      wasUnder: wasUnder,
      prices: prices,
      height:
          (AppPhones.cardPad +
                  AppPhones.photoHeight +
                  AppPhones.wordsTop +
                  (brand ? kind : 0) +
                  AppMarket.line(nameStyle, scaler) * lines +
                  AppPhones.kindTop +
                  kind * (dotsUnder ? 2 : 1) +
                  AppPhones.priceTop +
                  AppMarket.line(AppPhones.price(text), scaler) +
                  (wasUnder
                      ? AppPhones.wasTop +
                            AppMarket.line(AppPhones.was(text), scaler)
                      : 0) +
                  AppPhones.cardFoot)
              .ceilToDouble(),
    );
  }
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
/// The card taps as a whole to the product page.
/// ─────────────────────────────────────────────────────────────────────────────
class ProductCard extends StatelessWidget {
  /// The `/shop/products` or `/home` card payload. Nothing is hard-coded: a
  /// field the server did not send is a row the card does not draw.
  final Map<String, dynamic> product;

  final VoidCallback? onTap;

  /// Replaces "Notify me" on an out-of-stock card, when the caller has
  /// something better to offer.
  final VoidCallback? onNotifyMe;

  /// How tall the photograph is relative to its width.
  final double imageAspectRatio;

  /// The home page's tinted look. Null, everywhere else, is the white card.
  final ProductCardTint? tint;

  /// The look inside the flash sale's navy block.
  final ProductCardSale? sale;

  /// The look on the page that lists the phones of the shop, with the photo that
  /// page draws: whole, and as high as the one beside it.
  final ProductCardList? list;
  final Widget? photo;

  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.onNotifyMe,
    this.imageAspectRatio = 1,
    this.tint,
    this.sale,
    this.list,
    this.photo,
  }) : assert(
         (tint == null ? 0 : 1) +
                 (sale == null ? 0 : 1) +
                 (list == null ? 0 : 1) <=
             1,
         'A card wears one look.',
       );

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
    final list = this.list;
    final card = list != null
        ? _inList(context, list)
        : sale != null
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
                            // A cut-out has clear room round the phone already.
                            // The top keeps its inset, for the saving's tag.
                            inset: product['image_is_cutout'] == true
                                ? const EdgeInsets.fromLTRB(
                                    AppSpacing.s4,
                                    AppSpacing.s8,
                                    AppSpacing.s4,
                                    0,
                                  )
                                : const EdgeInsets.all(AppSpacing.s8),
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

    return AppPressableCard(
      onTap: _inStock ? onTap : (onNotifyMe ?? onTap),
      semanticLabel: _semanticLabel(name),
      child: card,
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
              cutoutPadding: AppHome.cutout,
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

  // ── In the list of phones ──────────────────────────────────────────────────
  String get _brand => '${product['brand'] ?? ''}'.trim();

  /// The name without the brand, which stands over it or over the whole list.
  String get _shortName {
    final name = withoutBrand(displayName(product['name']), _brand);
    return name.isEmpty ? 'Unnamed phone' : name;
  }

  String get _kind =>
      '${product['phone_type_label'] ?? ProductCondition.of(product).label}';

  /// The price to strike through. A "From" price has none, as on the white card.
  num? get _was => _inStock && !_priceVaries ? _mrp : null;

  double _priceWidth(BuildContext context, TextScaler scaler) =>
      labelWidth(context, inr(_price), AppPhones.price(context.text), scaler) +
      (_priceVaries
          ? AppPhones.fromGap +
                labelWidth(
                  context,
                  'From',
                  AppPhones.from(context.text),
                  scaler,
                )
          : 0) +
      1;

  /// How many of the colours have room in [room]; the rest are a number.
  int _dotsIn(BuildContext context, double room) {
    final count = _colours.length;
    for (var n = math.min(count, AppPhones.dots); n > 0; n--) {
      final more = count == n
          ? 0
          : AppPhones.dotGap +
                labelWidth(
                  context,
                  '+${count - n}',
                  AppPhones.kind(context.text),
                  MediaQuery.textScalerOf(context),
                );
      if (AppPhones.dotsWidth(n) + more <= room) return n;
    }
    return 0;
  }

  /// Whether the rating, or one of the colours, has room beside the condition.
  bool _kindFits(BuildContext context, double room) {
    final style = AppPhones.kind(context.text);
    final scaler = MediaQuery.textScalerOf(context);
    final free =
        room - labelWidth(context, _kind, style, scaler) - AppPhones.dotsGap;
    if (_rating case final rating?) {
      return AppPhones.dot +
              AppPhones.dotGap +
              labelWidth(context, rating.toStringAsFixed(1), style, scaler) <=
          free;
    }
    return _colours.length < 2 || _dotsIn(context, free) > 0;
  }

  Widget _inList(BuildContext context, ProductCardList list) {
    final colors = context.colors;
    final text = context.text;
    final scaler = MediaQuery.textScalerOf(context);
    final room = ProductCardList.roomIn(list.width);
    final nameStyle = AppPhones.name(text);
    final kindStyle = AppPhones.kind(text);
    final kindLine = AppMarket.line(kindStyle, scaler);
    final name = fitWhole(
      context,
      _shortName,
      nameStyle,
      width: room,
      lines: list.nameLines,
      least: AppPhones.nameLeast,
    );
    final kind = Text(_kind, maxLines: 1, style: kindStyle);

    return Container(
      width: list.width,
      height: list.height,
      padding: const EdgeInsets.fromLTRB(
        AppPhones.cardPad,
        AppPhones.cardPad,
        AppPhones.cardPad,
        0,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppPhones.cardR,
        boxShadow: context.market.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: AppPhones.photoHeight,
            decoration: BoxDecoration(
              gradient: AppPhones.panel(colors),
              borderRadius: AppPhones.panelR,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppPhones.photoSide,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints.loose(AppPhones.photo),
                      child: photo,
                    ),
                  ),
                ),
                if (!_inStock || _savingPct > 0)
                  Positioned(
                    left: AppPhones.tagAt,
                    top: AppPhones.tagAt,
                    child: _Tag.round(
                      context,
                      // As on the white card, a phone that cannot be bought has
                      // no saving to tell of.
                      label: _inStock ? '$_savingPct% Off' : 'Sold out',
                      background: _inStock
                          ? AppPhones.warm(colors)
                          : colors.surface,
                      foreground: _inStock
                          ? AppPhones.warmWords(colors)
                          : AppMarket.quiet(text),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppPhones.wordsSide,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppPhones.wordsTop),
                if (list.brand)
                  SizedBox(
                    height: kindLine,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(_brand, maxLines: 1, style: kindStyle),
                    ),
                  ),
                SizedBox(
                  height: AppMarket.line(nameStyle, scaler) * list.nameLines,
                  child: Text(
                    name.words,
                    maxLines: list.nameLines,
                    textScaler: name.scaler,
                    style: nameStyle,
                  ),
                ),
                const SizedBox(height: AppPhones.kindTop),
                if (list.dotsUnder) ...[
                  SizedBox(
                    height: kindLine,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: kind,
                    ),
                  ),
                  SizedBox(height: kindLine, child: _extras(context, room)),
                ] else
                  SizedBox(
                    height: kindLine,
                    child: Row(
                      children: [
                        // The words first: what is over is for the dots.
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: room),
                          child: FittedBox(fit: BoxFit.scaleDown, child: kind),
                        ),
                        const Spacer(),
                        _extras(
                          context,
                          room -
                              labelWidth(context, _kind, kindStyle, scaler) -
                              AppPhones.dotsGap,
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppPhones.priceTop),
                _inStock ? _listPrice(context, list) : _listNotify(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The rating, or else the colours.
  Widget _extras(BuildContext context, double room) {
    final colors = context.colors;
    final style = AppPhones.kind(context.text);
    if (_rating case final rating?) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppPhones.dotGap,
        children: [
          Icon(Icons.star_rounded, size: AppPhones.dot, color: colors.accent),
          Text(rating.toStringAsFixed(1), maxLines: 1, style: style),
        ],
      );
    }
    final colours = _colours;
    if (colours.length < 2) return const SizedBox.shrink();
    final shown = _dotsIn(context, room);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppPhones.dotGap,
      children: [
        for (final colour in colours.take(shown))
          Container(
            width: AppPhones.dot,
            height: AppPhones.dot,
            decoration: BoxDecoration(
              color: colour.fill(colors),
              shape: BoxShape.circle,
              border: Border.all(
                color: colors.borderStrong,
                width: AppSize.hairline,
              ),
            ),
          ),
        if (shown > 0 && colours.length > shown)
          Text('+${colours.length - shown}', maxLines: 1, style: style),
      ],
    );
  }

  Widget _listPrice(BuildContext context, ProductCardList list) {
    final text = context.text;
    final was = _was == null
        ? null
        : Text(inr(_was), maxLines: 1, style: AppPhones.was(text));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: AppMarket.line(
            AppPhones.price(text),
            MediaQuery.textScalerOf(context),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              if (_priceVaries) ...[
                Text(
                  'From',
                  textScaler: list.prices,
                  style: AppPhones.from(text),
                ),
                const SizedBox(width: AppPhones.fromGap),
              ],
              Text(
                inr(_price),
                maxLines: 1,
                textScaler: list.prices,
                style: AppPhones.price(text),
              ),
              if (was != null && !list.wasUnder) ...[
                const SizedBox(width: AppPhones.wasGap),
                was,
              ],
            ],
          ),
        ),
        if (was != null && list.wasUnder) ...[
          const SizedBox(height: AppPhones.wasTop),
          was,
        ],
      ],
    );
  }

  Widget _listNotify(BuildContext context) {
    final text = context.text;
    return SizedBox(
      height: AppMarket.line(
        AppPhones.price(text),
        MediaQuery.textScalerOf(context),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          spacing: AppPhones.notifyGap,
          children: [
            AppIcon(
              AppGlyph.bell,
              size: AppSize.iconTab,
              color: AppMarket.quiet(text),
            ),
            Text('Notify me', style: AppPhones.notify(text)),
          ],
        ),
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

  /// Round a bare photo.
  final EdgeInsets insets;

  const TintedPhotoPanel({
    super.key,
    required this.photo,
    required this.bare,
    required this.tint,
    required this.light,
    required this.soldOut,
    this.insets = AppHome.cutout,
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
                  margin: const EdgeInsets.all(AppSpacing.s8),
                  padding: const EdgeInsets.all(AppSpacing.s8),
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
  final EdgeInsets padding;
  final BorderRadius radius;
  final TextStyle? style;

  const _Tag({
    required this.label,
    required this.background,
    required this.foreground,
  }) : padding = const EdgeInsets.symmetric(
         horizontal: AppSpacing.s8,
         vertical: AppSpacing.s4 / 2,
       ),
       radius = AppRadius.smallR,
       style = null;

  /// The one of the list of phones.
  _Tag.round(
    BuildContext context, {
    required this.label,
    required this.background,
    required this.foreground,
  }) : padding = AppPhones.tagPad,
       radius = AppRadius.chipR,
       style = AppPhones.tag(context.text, foreground);

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(color: background, borderRadius: radius),
    child: Text(
      label,
      style:
          style ??
          context.text.caption.copyWith(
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
