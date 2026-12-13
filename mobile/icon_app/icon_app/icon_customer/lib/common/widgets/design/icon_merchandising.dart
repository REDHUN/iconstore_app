import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/colors/app_colors.dart';

import '../../../core/design.dart';
import '../../../core/motion.dart';
import '../common.dart' show AppHaptics, NetImage;
import '../animations/animated_page_indicator.dart';
import 'icon_primitives.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Merchandising: banners, trust indicators, categories, brand chips.
/// All driven by the data the Odoo store content models return.
/// ─────────────────────────────────────────────────────────────────────────────

/// Parses a `#RRGGBB` or `#AARRGGBB` value from the backend.
Color iconHexColor(Object? value, Color fallback) =>
    AppColors.fromHex(value, fallback);

/// The promotional carousel.
///
/// Full-width inside the screen's 16 dp padding, a fixed 2:1 aspect ratio so
/// artwork is never distorted, autoplay that stops the moment a finger lands
/// on it, and a pagination indicator that tracks the drag rather than jumping
/// at the end of it.
class IconBannerCarousel extends StatefulWidget {
  /// Banner maps from `/shop/home`.
  final List<dynamic> banners;
  final void Function(Map<String, dynamic> banner) onTap;

  /// How long each banner is held before the carousel moves on.
  final Duration hold;

  const IconBannerCarousel({
    super.key,
    required this.banners,
    required this.onTap,
    this.hold = const Duration(seconds: 5),
  });

  @override
  State<IconBannerCarousel> createState() => _IconBannerCarouselState();
}

class _IconBannerCarouselState extends State<IconBannerCarousel> {
  static const _slide = Duration(milliseconds: 420);

  final _page = PageController();
  Timer? _auto;

  /// Fractional page, so the indicator can follow a drag.
  double _position = 0;

  int get _count => widget.banners.length;

  @override
  void initState() {
    super.initState();
    _page.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Autoplay is armed here and not in initState because whether it runs at
    // all depends on the reduced-motion setting, which lives in MediaQuery —
    // an inherited widget, and so off limits until dependencies are in place.
    // It is also the right hook for the setting being changed mid-session.
    _arm();
  }

  void _onScroll() {
    final p = _page.page;
    if (p != null && mounted) setState(() => _position = p);
  }

  @override
  void didUpdateWidget(covariant IconBannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Banners arrive after the first build, and can change on a refresh.
    if (oldWidget.banners.length != widget.banners.length) {
      if (_position >= _count && _page.hasClients) _page.jumpToPage(0);
      _arm();
    }
  }

  /// (Re)arms autoplay. A single banner never slides.
  void _arm() {
    _auto?.cancel();
    // Someone who has asked the system to cut animation does not want a
    // carousel moving under them either; the banners stay swipeable.
    //
    // TickerMode is false while the Store sits offstage behind another tab,
    // where a carousel advancing costs a frame a few seconds for something
    // nobody can see. Reading it here also subscribes us, so
    // didChangeDependencies re-arms when the tab comes back.
    if (_count < 2 ||
        !mounted ||
        !TickerMode.valuesOf(context).enabled ||
        reducedMotion(context)) {
      return;
    }
    _auto = Timer.periodic(widget.hold, (_) {
      if (!mounted || !_page.hasClients) return;
      _page.animateToPage(
        (_position.round() + 1) % _count,
        duration: _slide,
        curve: Motion.move,
      );
    });
  }

  @override
  void dispose() {
    _auto?.cancel();
    _page.removeListener(_onScroll);
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_count == 0) return const SizedBox.shrink();
    final d = IconDesign.of(context);
    // 2:1 within the screen's own padding. An aspect ratio rather than a fixed
    // height, so a small phone and a large one both show the whole banner.
    final width = MediaQuery.sizeOf(context).width - IconSpace.screen * 2;
    final height = (width / 2).clamp(140.0, 240.0);

    return Column(
      children: [
        SizedBox(
          height: height,
          child: Listener(
            // Autoplay pauses while the user is in control, and resumes when
            // they let go — a banner sliding out from under a thumb is the
            // fastest way to make a carousel feel broken.
            onPointerDown: (_) => _auto?.cancel(),
            onPointerUp: (_) => _arm(),
            onPointerCancel: (_) => _arm(),
            child: PageView.builder(
              controller: _page,
              itemCount: _count,
              padEnds: true,
              itemBuilder: (_, i) {
                final b = Map<String, dynamic>.from(widget.banners[i] as Map);
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: IconSpace.screen,
                  ),
                  child: _BannerCard(banner: b, onTap: () => widget.onTap(b)),
                );
              },
            ),
          ),
        ),
        if (_count > 1) ...[
          const SizedBox(height: IconSpace.md),
          AnimatedPageIndicator(
            count: _count,
            page: _position,
            active: d.primary,
            inactive: d.border,
          ),
        ],
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  final Map<String, dynamic> banner;
  final VoidCallback onTap;

  const _BannerCard({required this.banner, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final image = banner['image'] as String?;
    final hasImage = image != null && image.isNotEmpty;
    final imageOnly = '${banner['type'] ?? 'content'}' == 'image';

    final radius = BorderRadius.circular(IconRadius.lg);

    // 'image': the artwork carries the whole message and the app draws nothing
    // over it. The card stays a neutral panel while it loads, so an unloaded
    // banner reads as an empty card rather than a slab of brand colour.
    if (imageOnly) {
      return IconPressable(
        child: Material(
          color: d.imageBackground,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: hasImage
                ? NetImage(
                    image,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    bleed: true,
                  )
                : const SizedBox.expand(),
          ),
        ),
      );
    }

    final start = iconHexColor(banner['bg_color'], d.primary);
    final end = iconHexColor(banner['bg_color_end'], start);
    final fg = iconHexColor(banner['text_color'], AppColors.white);
    final badge = '${banner['badge'] ?? ''}';
    final cta = '${banner['cta_label'] ?? 'Shop now'}';

    return IconPressable(
      child: Material(
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            // A flat fill unless the shop team set a second colour; the
            // gradient is theirs to ask for, not a default decoration.
            color: start == end ? start : null,
            gradient: start == end
                ? null
                : LinearGradient(
                    colors: [start, end],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                if (hasImage)
                  Positioned(
                    right: 0,
                    top: 6,
                    bottom: 6,
                    width: 128,
                    child: LayoutBuilder(
                      builder: (_, c) => NetImage(image, height: c.maxHeight),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    IconSpace.lg,
                    IconSpace.lg,
                    hasImage ? 136 : IconSpace.lg,
                    IconSpace.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (badge.isNotEmpty) ...[
                              IconBadge.accent(badge),
                              const SizedBox(height: IconSpace.sm),
                            ],
                            Flexible(
                              child: Text(
                                '${banner['headline'] ?? ''}',
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: IconType.page.copyWith(
                                  color: fg,
                                  fontSize: 21,
                                  height: 1.18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: IconSpace.sm),
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 7, 11, 7),
                        decoration: BoxDecoration(
                          color: IconPalette.accent,
                          borderRadius: BorderRadius.circular(IconRadius.pill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                cta,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: IconType.button.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: IconPalette.onAccent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: IconPalette.onAccent,
                            ),
                          ],
                        ),
                      ),
                    ],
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

/// The icons the backend's USP keys map to.
const _kTrustIcons = {
  'warranty': Icons.verified_user_outlined,
  'replacement': Icons.autorenew_rounded,
  'delivery': Icons.local_shipping_outlined,
  'tested': Icons.fact_check_outlined,
  'payment': Icons.lock_outline_rounded,
};

/// The warranty / replacement / delivery strip.
///
/// One row, hairline-bounded, with the items separated by dividers instead of
/// each sitting in its own card: three cards for three short phrases was most
/// of the vertical space above the fold.
///
/// The labels come from the server, so what is advertised here is whatever the
/// business actually offers — the app does not invent a warranty period.
class IconTrustIndicator extends StatelessWidget {
  /// Maps of `{'icon': 'warranty', 'label': '12-month warranty'}`.
  final List<dynamic> items;

  const IconTrustIndicator({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final d = IconDesign.of(context);
    // Equal columns, icon above the words, and the words allowed two lines.
    // The strip used to be one row of truncated labels, so "12-month
    // warranty" arrived as "12-month warr…" — a reassurance nobody can read
    // is worse than no strip at all. Nothing here ellipsises.
    return Padding(
      padding: IconSpace.screenH,
      child: Container(
        decoration: BoxDecoration(
          color: d.card,
          borderRadius: BorderRadius.circular(IconRadius.xxl),
          border: Border.all(color: d.border),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  VerticalDivider(width: 1, thickness: 1, color: d.border),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 14,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _kTrustIcons['${(items[i] as Map)['icon']}'] ??
                              Icons.check_circle_outline,
                          size: 20,
                          color: d.primary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${items[i]['label']}',
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          style: IconType.captionSm.copyWith(
                            fontWeight: FontWeight.w500,
                            height: 1.25,
                            color: d.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One shopping category: image on a neutral tile, label underneath.
class IconCategoryItem extends StatelessWidget {
  final String label;
  final String? image;

  /// A glyph to fall back to when the category has no artwork yet.
  final IconData fallbackIcon;
  final Color? tileColor;
  final VoidCallback onTap;

  const IconCategoryItem({
    super.key,
    required this.label,
    required this.onTap,
    this.image,
    this.fallbackIcon = Icons.smartphone_outlined,
    this.tileColor,
  });

  /// Tile plus the gap plus two lines of label — the tallest the item gets at
  /// the default text size. Five of these fit across a 360 dp phone.
  static const tileSize = 64.0;
  static const extent = tileSize + 6 + 30;

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final hasImage = image != null && image!.isNotEmpty;
    return IconPressable(
      onTap: onTap,
      child: SizedBox(
        width: 68,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: tileSize,
              height: tileSize,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: tileColor ?? d.imageBackground,
                borderRadius: BorderRadius.circular(IconRadius.xxl),
              ),
              child: hasImage
                  ? NetImage(image, height: tileSize - 14)
                  : Center(
                      child: Icon(fallbackIcon, size: 26, color: d.primary),
                    ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: IconType.badge.copyWith(
                height: 1.2,
                fontWeight: FontWeight.w600,
                color: d.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A horizontal strip of [IconCategoryItem]s.
class IconCategoryStrip extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;

  const IconCategoryStrip({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    // Grows with the text-size setting so a two-line label is never clipped.
    final scale = MediaQuery.textScalerOf(context).scale(11) / 11;
    return SizedBox(
      height: IconCategoryItem.extent + (scale - 1).clamp(0, 1.5) * 26,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: IconSpace.screenH,
        itemCount: itemCount,
        clipBehavior: Clip.none,
        separatorBuilder: (_, _) => const SizedBox(width: IconSpace.md),
        itemBuilder: itemBuilder,
      ),
    );
  }
}

/// A brand filter chip. Dark green when selected, white with a hairline when
/// not; an optional logo sits to the left of the name.
class IconBrandChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? logo;

  const IconBrandChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.logo,
  });

  static const height = 38.0;

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final hasLogo = logo != null && logo!.isNotEmpty;
    return AnimatedContainer(
      duration: motionOf(context, Motion.micro),
      curve: Motion.enter,
      height: height,
      decoration: ShapeDecoration(
        color: selected ? d.primary : d.card,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? d.primary : d.border),
        ),
      ),
      child: Material(
        color: AppColors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            AppHaptics.tap();
            onTap();
          },
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: hasLogo ? 10 : 15),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasLogo) ...[
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: NetImage(logo, height: 18),
                  ),
                  const SizedBox(width: 6),
                ],
                AnimatedDefaultTextStyle(
                  duration: motionOf(context, Motion.micro),
                  style: IconType.label.copyWith(
                    color: selected ? AppColors.white : d.textPrimary,
                  ),
                  child: Text(label, maxLines: 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A scrolling row of [IconBrandChip]s.
class IconBrandChipRow extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;

  const IconBrandChipRow({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: IconBrandChip.height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: IconSpace.screenH,
        itemCount: itemCount,
        clipBehavior: Clip.none,
        separatorBuilder: (_, _) => const SizedBox(width: IconSpace.sm),
        itemBuilder: itemBuilder,
      ),
    );
  }
}

/// Horizontal filter chips for store phone types (`All phones`, `Brand New`,
/// `Pre-Owned`, `iCON Renewed`).
///
/// These read the same as the badge the server puts on a product card and as
/// the Shop by Condition tiles on the home page: filtering on `Pre-Owned` has
/// to come back with phones badged `Pre-Owned`. The server side of the pairing
/// is `STOREFRONT_PHONE_TYPE_LABELS` in `icon_refurb/models/product_template.py`.
class IconPhoneTypeChipRow extends StatelessWidget {
  static const types = <MapEntry<String?, String>>[
    MapEntry(null, 'All phones'),
    MapEntry('new', 'Brand New'),
    MapEntry('refurbished', 'iCON Renewed'),
    MapEntry('used', 'Pre-Owned'),
  ];

  final String? selectedType;
  final ValueChanged<String?> onSelected;

  const IconPhoneTypeChipRow({
    super.key,
    required this.selectedType,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return IconBrandChipRow(
      itemCount: types.length,
      itemBuilder: (_, i) {
        final entry = types[i];
        return IconBrandChip(
          label: entry.value,
          selected: selectedType == entry.key,
          onTap: () => onSelected(entry.key),
        );
      },
    );
  }
}
