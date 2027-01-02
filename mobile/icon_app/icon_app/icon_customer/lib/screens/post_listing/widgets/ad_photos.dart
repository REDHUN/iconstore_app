import 'package:flutter/material.dart';

import '../../../common/widgets/listing_picture.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../market/widgets/market_filter_bar.dart' show MarketSheetHandle;
import '../../repair_landing/widgets/repair_card.dart' show RepairGrid;
import '../post_listing_view_model.dart';
import 'ad_parts.dart';

/// What can be done with a photo of the ad.
enum AdPhotoAction { cover, remove }

/// Asks what to do with a photo. The cover can only be removed.
Future<AdPhotoAction?> askAboutPhoto(
  BuildContext context, {
  required bool isCover,
}) => showAppSheet<AdPhotoAction>(
  context: context,
  radius: AppNewAd.sheetR,
  handle: const MarketSheetHandle(),
  builder: (context) => AdSheet(
    title: 'This photo',
    rows: [
      if (!isCover)
        AdSheetRow(
          glyph: AppGlyph.star,
          name: 'Use as the cover',
          onTap: () => Navigator.pop(context, AdPhotoAction.cover),
        ),
      AdSheetRow(
        glyph: AppGlyph.trash,
        name: 'Remove',
        color: context.colors.danger,
        onTap: () => Navigator.pop(context, AdPhotoAction.remove),
      ),
    ],
  ),
);

/// The photos of the ad in their boxes, and the boxes that are still free.
class AdPhotos extends StatelessWidget {
  final List<ListingPhotoDraft> photos;
  final VoidCallback onAdd;
  final ValueChanged<int> onPhoto;
  final ValueChanged<int> onRemove;

  const AdPhotos({
    super.key,
    required this.photos,
    required this.onAdd,
    required this.onPhoto,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => RepairGrid(
      count: PostListingViewModel.maxPhotos,
      columns: box.maxWidth >= AppNewAd.wide ? 6 : 3,
      gap: AppNewAd.gap,
      lineGap: AppNewAd.gap,
      builder: (context, i) => SizedBox(
        height: AppNewAd.photo,
        child: i < photos.length
            ? _Photo(
                // The picture goes with its photo when the cover changes.
                key: ObjectKey(photos[i]),
                photo: photos[i],
                index: i,
                count: photos.length,
                onTap: () => onPhoto(i),
                onRemove: () => onRemove(i),
              )
            : i == photos.length
            ? _add(context)
            : _free(context),
      ),
    ),
  );

  Widget _add(BuildContext context) {
    final words = photos.isEmpty ? 'Add photos' : 'Add more';
    final ink = context.market.onFill;
    return AppPressable(
      onTap: onAdd,
      semanticLabel: words,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppNewAd.photoSide),
        decoration: BoxDecoration(
          color: context.market.fill,
          borderRadius: AppNewAd.photoR,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(AppGlyph.camera, size: AppNewAd.photoIcon, color: ink),
            const SizedBox(height: AppNewAd.photoWordsTop),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                words,
                maxLines: 1,
                style: AppNewAd.photoWords(context.text, ink),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A screen reader has the dark box for it.
  Widget _free(BuildContext context) => ExcludeSemantics(
    child: AppCard(
      radius: AppNewAd.photoRadius,
      dashed: true,
      dashColor: AppNewAd.photoDash(context.colors),
      color: AppNewAd.photoEmpty(context.colors),
      onTap: onAdd,
      child: Center(
        child: AppIcon(
          AppGlyph.plus,
          size: AppNewAd.photoPlus,
          color: AppNewAd.tileMark(context.colors),
        ),
      ),
    ),
  );
}

class _Photo extends StatelessWidget {
  final ListingPhotoDraft photo;
  final int index;
  final int count;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _Photo({
    super.key,
    required this.photo,
    required this.index,
    required this.count,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      AppPressable(
        onTap: onTap,
        semanticLabel: index == 0
            ? 'Cover photo'
            : 'Photo ${index + 1} of $count',
        child: ClipRRect(
          borderRadius: AppNewAd.photoR,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: AppNewAd.photoEmpty(context.colors),
                child: _picture(context),
              ),
              if (index == 0)
                Positioned(
                  left: AppNewAd.coverAt,
                  right: AppNewAd.coverAt,
                  bottom: AppNewAd.coverAt,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight: AppNewAd.cover,
                        ),
                        padding: AppNewAd.coverPad,
                        decoration: BoxDecoration(
                          color: context.market.fill,
                          borderRadius: AppRadius.chipR,
                        ),
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Text(
                            'Cover',
                            style: AppNewAd.coverWords(
                              context.text,
                              context.market.onFill,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      Positioned(
        top: 0,
        right: 0,
        width: AppNewAd.crossTap,
        height: AppNewAd.crossTap,
        child: AppPressable(
          onTap: onRemove,
          enforceMinTap: false,
          semanticLabel: 'Remove photo ${index + 1}',
          child: Align(
            alignment: Alignment.topRight,
            child: Container(
              width: AppNewAd.cross,
              height: AppNewAd.cross,
              margin: const EdgeInsets.all(AppNewAd.crossAt),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.colors.surface,
                shape: BoxShape.circle,
                boxShadow: context.market.chipShadow,
              ),
              child: AppIcon(
                AppGlyph.close,
                size: AppNewAd.crossIcon,
                color: AppMarket.ink(context.text),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _picture(BuildContext context) {
    final url = (photo.url ?? '').trim();
    final ImageProvider? picture = photo.bytes != null
        ? MemoryImage(photo.bytes!)
        : url.isEmpty
        ? null
        : ListingPicture.picture(url);
    if (picture == null) return _unread(context);
    return LayoutBuilder(
      builder: (context, box) => Image(
        // Six photos at their full size would take a lot of memory.
        image: ResizeImage(
          picture,
          width:
              (box.maxWidth *
                      AppMarket.photoRead *
                      MediaQuery.devicePixelRatioOf(context))
                  .round(),
        ),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (context, _, _) => _unread(context),
      ),
    );
  }

  Widget _unread(BuildContext context) => Center(
    child: AppIcon(
      AppGlyph.camera,
      size: AppNewAd.photoIcon,
      color: AppNewAd.tileMark(context.colors),
    ),
  );
}
