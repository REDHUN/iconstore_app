import 'package:flutter/material.dart';

import '../../../common/widgets/animations/animated_page_indicator.dart';
import '../../../common/widgets/common.dart';
import '../../../core/design.dart';

/// Swipeable hero photo gallery with variant-aware discount pill badge.
class ProductHero extends StatefulWidget {
  final Map<String, dynamic> product;
  final Map<String, dynamic>? selectedVariant;
  final int savingPct;
  final Object? heroTag;

  const ProductHero({
    super.key,
    required this.product,
    this.selectedVariant,
    required this.savingPct,
    this.heroTag,
  });

  @override
  State<ProductHero> createState() => _ProductHeroState();
}

class _ProductHeroState extends State<ProductHero> {
  final PageController _page = PageController();
  double _position = 0;

  @override
  void initState() {
    super.initState();
    _page.addListener(_onScroll);
  }

  void _onScroll() {
    final p = _page.page;
    if (p != null && mounted) setState(() => _position = p);
  }

  @override
  void didUpdateWidget(covariant ProductHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedVariant?['product_id'] !=
        widget.selectedVariant?['product_id']) {
      _position = 0;
      if (_page.hasClients) {
        _page.jumpToPage(0);
      }
    }
  }

  @override
  void dispose() {
    _page.removeListener(_onScroll);
    _page.dispose();
    super.dispose();
  }

  List<String> _imageUrls() {
    final urls = <String>[];
    void addRaw(Object? raw) {
      if (raw is List) {
        for (final item in raw) {
          final s = item?.toString().trim();
          if (s != null && s.isNotEmpty && s != 'false' && s != 'null') {
            if (!urls.contains(s)) urls.add(s);
          }
        }
      }
    }

    // Prefer variant-specific images when the selected color/variant has its own.
    final v = widget.selectedVariant;
    if (v != null) {
      addRaw(v['images']);
      final vImg = v['image']?.toString().trim();
      if (vImg != null &&
          vImg.isNotEmpty &&
          vImg != 'false' &&
          vImg != 'null' &&
          !urls.contains(vImg)) {
        urls.insert(0, vImg);
      }
    }

    if (urls.isEmpty) {
      addRaw(widget.product['images']);
      final primary = widget.product['image']?.toString().trim();
      if (primary != null &&
          primary.isNotEmpty &&
          primary != 'false' &&
          primary != 'null' &&
          !urls.contains(primary)) {
        urls.insert(0, primary);
      }
    }
    return urls;
  }

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final urls = _imageUrls();
    final count = urls.length;

    return Column(
      children: [
        Container(
          height: 320,
          decoration: BoxDecoration(
            // The photo sits on the warm surface tint with no hairline: a
            // border around a full-bleed product shot reads as a second,
            // competing edge next to the card stack below it.
            color: d.imageBackground,
            borderRadius: BorderRadius.circular(IconRadius.hero),
          ),
          child: Stack(
            children: [
              // A soft disc behind the device, so a phone photographed on
              // white still reads as an object sitting on the tint rather
              // than a white rectangle pasted onto it.
              Positioned.fill(
                child: Center(
                  child: Container(
                    width: 232,
                    height: 232,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: d.card.withValues(alpha: 0.72),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(IconRadius.hero),
                  child: count <= 1
                      ? Hero(
                          key: ValueKey(urls.join('|')),
                          tag:
                              widget.heroTag ??
                              'product-image-${widget.product['id']}',
                          child: NetImage(
                            count == 1 ? urls.first : null,
                            height: 320,
                          ),
                        )
                      : PageView.builder(
                          key: ValueKey(urls.join('|')),
                          controller: _page,
                          itemCount: count,
                          itemBuilder: (_, i) {
                            final img = NetImage(urls[i], height: 320);
                            if (i == 0) {
                              return Hero(
                                tag:
                                    widget.heroTag ??
                                    'product-image-${widget.product['id']}',
                                child: img,
                              );
                            }
                            return img;
                          },
                        ),
                ),
              ),
              if (widget.savingPct > 0)
                Positioned(
                  top: 14,
                  left: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: d.primary,
                      borderRadius: BorderRadius.circular(IconRadius.pill),
                    ),
                    child: Text(
                      '${widget.savingPct}% off',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.1,
                        // Lime on the dark green, matching the discount pill
                        // the product cards use, so one saving reads the same
                        // way in the grid and on the page it opens.
                        color: d.accent,
                      ),
                    ),
                  ),
                ),
              if (count > 1)
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: d.textPrimary.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(IconRadius.pill),
                    ),
                    child: Text(
                      '${_position.round().clamp(0, count - 1) + 1} / $count',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: d.card,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (count > 1) ...[
          const SizedBox(height: IconSpace.sm + 2),
          AnimatedPageIndicator(
            count: count,
            page: _position,
            active: d.primary,
            inactive: d.border,
          ),
        ],
      ],
    );
  }
}
