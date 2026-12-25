import 'package:flutter/material.dart';

import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';

/// The campaign banners at the top of the home page.
///
/// Image-only: the headline, the sub-head and the button the section used to
/// draw over the picture are gone. A campaign banner is artwork that the
/// marketing team sets the words into, and a second set of words laid over it
/// in app type fought the first set — most often illegibly, because the app
/// could not know what was behind them.
///
/// [BannerCarousel] owns the behaviour: it advances itself, fills the active
/// dot as a progress bar, and stops dead under reduced motion.
class BannerCarouselSection extends StatelessWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  const BannerCarouselSection({
    super.key,
    required this.section,
    required this.onAction,
  });

  /// The action a banner carries. Newer payloads nest it under `action`; the
  /// older ones name the target with a flat `category_id` / `brand_id` /
  /// `product_id`, and both are still served.
  NavActionModel _actionFor(Map<String, dynamic> b) {
    if (b['action'] is Map) return NavActionModel.fromJson(b['action']);
    return NavActionModel(
      type: '${b['action'] ?? 'products'}',
      targetId: (b['category_id'] ?? b['brand_id'] ?? b['product_id']) as int?,
      title: b['headline']?.toString(),
      url: b['url']?.toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final banners = section.items;
    if (banners.isEmpty) return const SizedBox.shrink();

    final cfg = section.config;

    // No padding here: the carousel takes the full width and holds the gutter
    // itself, which is what lets the next banner peek past it. Padding it here
    // as well inset every banner twice -- the reason they came out narrower
    // than the cards under them.
    return BannerCarousel(
      aspectRatio: cfg.aspectRatio,
      hold: Duration(seconds: cfg.intervalSeconds),
      slides: [
        for (final b in banners)
          BannerSlide(
            imageUrl: (b['image'] ?? b['image_url'])?.toString(),
            // The banner's own headline is what it is announcing, so it is
            // what a screen reader should hear even though nothing is drawn.
            semanticLabel: [
              '${b['headline'] ?? b['title'] ?? 'Offer'}'.trim(),
              '${b['subtitle'] ?? ''}'.trim(),
            ].where((s) => s.isNotEmpty).join('. '),
            onTap: () => onAction(_actionFor(b)),
          ),
      ],
    );
  }
}
