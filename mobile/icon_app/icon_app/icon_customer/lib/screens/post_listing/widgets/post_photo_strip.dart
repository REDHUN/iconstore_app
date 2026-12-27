import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../common/widgets/common.dart';
import '../../../theme/theme.dart';
import '../post_listing_view_model.dart';

/// Horizontal photo gallery strip allowing photo addition, removal, and cover promotion.
class PostPhotoStrip extends StatelessWidget {
  final List<ListingPhotoDraft> photos;
  final int maxPhotos;
  final VoidCallback onAddPhotos;
  final ValueChanged<int> onRemoveAt;
  final ValueChanged<int> onMakeCoverAt;

  const PostPhotoStrip({
    super.key,
    required this.photos,
    required this.maxPhotos,
    required this.onAddPhotos,
    required this.onRemoveAt,
    required this.onMakeCoverAt,
  });

  @override
  Widget build(BuildContext context) {
    Widget thumb(int i) {
      final p = photos[i];
      return Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 96,
              height: 96,
              child: p.bytes != null
                  ? Image.memory(p.bytes!, fit: BoxFit.cover)
                  : Image(
                      image: CachedNetworkImageProvider(p.url!),
                      fit: BoxFit.cover,
                    ),
            ),
          ),
          if (i == 0)
            const Positioned(left: 6, bottom: 6, child: DarkBadge('Cover')),
          Positioned(
            top: -6,
            right: -6,
            child: Material(
              color: context.colors.textPrimary,
              shape: CircleBorder(
                side: BorderSide(color: context.colors.surface, width: 2),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => onRemoveAt(i),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close,
                    size: 14,
                    color: context.colors.textOnInverse,
                  ),
                ),
              ),
            ),
          ),
          if (i > 0)
            Positioned(
              top: -6,
              left: -6,
              child: Material(
                color: context.colors.surface,
                shape: CircleBorder(
                  side: BorderSide(color: context.colors.borderHairline),
                ),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => onMakeCoverAt(i),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.star_outline, size: 14),
                  ),
                ),
              ),
            ),
        ],
      );
    }

    return SizedBox(
      height: 108,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(top: 8, right: 8),
        children: [
          if (photos.length < maxPhotos)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Material(
                color: photos.isEmpty
                    ? context.colors.actionPrimary
                    : context.colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: photos.isEmpty
                      ? BorderSide.none
                      : BorderSide(color: context.colors.borderHairline),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: onAddPhotos,
                  child: SizedBox(
                    width: 96,
                    height: 96,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_a_photo_outlined,
                          color: photos.isEmpty
                              ? context.colors.markOn(
                                  context.colors.actionPrimary,
                                )
                              : context.colors.mainInk,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          photos.isEmpty
                              ? 'Add photos'
                              : '${photos.length}/$maxPhotos',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: photos.isEmpty
                                ? context.colors.onActionPrimary
                                : context.colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          for (var i = 0; i < photos.length; i++)
            Padding(padding: const EdgeInsets.only(right: 14), child: thumb(i)),
        ],
      ),
    );
  }
}
