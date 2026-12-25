import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../common/widgets/common.dart' show NetImage;
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../common/widgets/design/icon_product.dart';
import '../../../common/widgets/store_product_widgets.dart';
import '../../../core/colors/legacy_colors.dart';
import '../../../core/design.dart';
import '../../../state/wishlist_controller.dart';
import 'wishlist_card.dart';
import '../models/home_layout_model.dart';

/// Lazy video product carousel.
///
/// Renders lightweight thumbnail cards with a play button and opens video
/// playback only on demand when the customer taps a card.
class VideoCarouselSection extends StatelessWidget {
  final HomeSectionModel section;
  final WishlistController wishlist;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;
  final ValueChanged<NavActionModel> onAction;

  const VideoCarouselSection({
    super.key,
    required this.section,
    required this.wishlist,
    required this.onProductTap,
    required this.onAction,
  });

  Future<void> _openVideoModal(
    BuildContext context,
    Map<String, dynamic> item,
    Map<String, dynamic>? linkedProduct,
  ) async {
    final videoUrl = '${item['video_url'] ?? ''}'.trim();
    final title =
        '${item['title'] ?? linkedProduct?['name'] ?? 'Product Video'}';
    final thumb = (item['image_url'] ?? linkedProduct?['image']) as String?;
    final uri = Uri.tryParse(videoUrl);
    final validVideo =
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;

    if (!validVideo && linkedProduct != null) {
      onProductTap(linkedProduct, 'video-${section.id}');
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: IconDesign.of(context).card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(IconRadius.xxl),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(IconSpace.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: IconType.section,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Close video',
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: IconSpace.md),
              if (thumb != null && thumb.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(IconRadius.lg),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        NetImage(
                          thumb,
                          height: 180,
                          fit: BoxFit.cover,
                          bleed: true,
                        ),
                        Container(color: LegacyColors.black26),
                        const Center(
                          child: Icon(
                            Icons.play_circle_filled_rounded,
                            size: 56,
                            color: LegacyColors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: IconSpace.lg),
              if (validVideo)
                ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Watch Video'),
                ),
              if (linkedProduct != null) ...[
                const SizedBox(height: IconSpace.sm),
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    onProductTap(linkedProduct, 'video-${section.id}');
                  },
                  child: const Text('View Phone Details'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = section.items;
    if (items.isEmpty) return const SizedBox.shrink();

    final cfg = section.config;
    final scope = 'video-${section.id}';
    final count = items.length.clamp(0, cfg.limit);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cfg.showHeader && (section.title ?? '').isNotEmpty) ...[
          IconSectionHeader(
            section.title!,
            trailing: section.subtitle,
            actionLabel: cfg.showViewAll && section.action.type != 'none'
                ? cfg.viewAllLabel
                : null,
            onAction: cfg.showViewAll && section.action.type != 'none'
                ? () => onAction(section.action)
                : null,
          ),
          const SizedBox(height: IconSpace.heading),
        ],
        IconProductRail(
          itemCount: count,
          cardStyle: IconProductCardStyle.video,
          cardWidth: cfg.cardWidth,
          itemBuilder: (_, i) {
            final item = items[i];
            final rawProduct = item['product'];
            final product = rawProduct is Map
                ? Map<String, dynamic>.from(rawProduct)
                : <String, dynamic>{
                    'id': item['product_id'] ?? item['id'] ?? i,
                    'name': item['title'] ?? '',
                    'image': item['image_url'],
                    'price': 0,
                  };
            final pid = product['id'] as int? ?? 0;
            final duration = item['video_duration'] as String?;

            return WishlistCard(
              wishlist: wishlist,
              productId: pid,
              builder: (favourited, toggle) => StoreProductCard(
                product: product,
                style: IconProductCardStyle.video,
                heroScope: scope,
                wishlisted: favourited,
                onWishlist: rawProduct is Map ? toggle : null,
                videoDuration: duration,
                onPlayVideo: () => _openVideoModal(
                  context,
                  item,
                  rawProduct is Map ? product : null,
                ),
                onTap: () {
                  if (rawProduct is Map) {
                    onProductTap(product, scope);
                  } else {
                    _openVideoModal(context, item, null);
                  }
                },
              ),
            );
          },
        ),
      ],
    );
  }
}
