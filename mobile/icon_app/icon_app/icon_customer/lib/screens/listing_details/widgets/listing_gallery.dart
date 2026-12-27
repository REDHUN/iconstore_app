import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/listing_picture.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// Says what kind of picture the photo at [url] turned out to be.
typedef ShapeKnown = void Function(String url, PictureShape shape);

/// ─────────────────────────────────────────────────────────────────────────────
/// The photos of an ad, from the top of the screen down to under the sheet.
///
/// A picture from the catalogue has a clear ground: the phone stands on the blue,
/// whole, with a light behind it and nothing on top of it. A seller's own photo
/// fills the area. [ListingPicture] says which is which.
/// ─────────────────────────────────────────────────────────────────────────────
class ListingGallery extends StatelessWidget {
  final List<String> photos;

  /// What the photos are of, for a screen reader.
  final String name;
  final int index;
  final ValueChanged<int> onPageChanged;
  final ShapeKnown onShape;

  const ListingGallery({
    super.key,
    required this.photos,
    required this.name,
    required this.index,
    required this.onPageChanged,
    required this.onShape,
  });

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) return const _NoPhoto();
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: photos.length,
          onPageChanged: onPageChanged,
          itemBuilder: (_, i) => Semantics(
            image: true,
            button: true,
            label: photos.length == 1
                ? 'Photo of $name'
                : 'Photo ${i + 1} of ${photos.length} of $name',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PhotoViewerScreen(urls: photos, initial: i),
                ),
              ),
              child: _Photo(
                photos[i],
                key: ValueKey(photos[i]),
                aboveDots: photos.length > 1,
                onShape: onShape,
              ),
            ),
          ),
        ),
        if (photos.length > 1)
          Positioned(
            left: 0,
            right: 0,
            bottom: AppListing.overlap + AppListing.dotsFoot,
            child: IgnorePointer(
              child: Center(
                child: _Dots(count: photos.length, open: index),
              ),
            ),
          ),
      ],
    );
  }
}

class _Photo extends StatefulWidget {
  final String url;
  final bool aboveDots;
  final ShapeKnown onShape;

  const _Photo(
    this.url, {
    super.key,
    required this.aboveDots,
    required this.onShape,
  });

  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> {
  /// Null until it is known. Only the blue is shown until then, so that a photo
  /// never changes size in front of the buyer.
  PictureShape? _shape;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  Future<void> _ask() async {
    final shape =
        await ListingPicture.shapeOf(widget.url) ?? PictureShape.photo;
    if (!mounted) return;
    setState(() => _shape = shape);
    widget.onShape(widget.url, shape);
  }

  Widget _image(BoxFit fit, double width) => Image(
    image: ResizeImage(
      ListingPicture.picture(widget.url),
      width: (width * MediaQuery.devicePixelRatioOf(context)).round(),
    ),
    fit: fit,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => const _NoPhoto(),
    frameBuilder: (context, child, frame, ready) => ready
        ? child
        : AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: AppMotion.of(context, AppMotion.standard),
            child: child,
          ),
  );

  @override
  Widget build(BuildContext context) {
    final shape = _shape;
    if (shape == null) return const SizedBox.expand();
    return LayoutBuilder(
      builder: (context, box) {
        final area = box.biggest;
        if (!shape.clear) {
          return SizedBox.expand(
            child: _image(BoxFit.cover, area.width * AppMarket.photoRead),
          );
        }
        final stand = _stand(context, area);
        final place = shape.placeIn(stand);
        final size = area.height / AppListing.stage;
        final radius = AppListing.lightRadius * size;
        final phone = shape.phone.width * place.width;
        final shade = Size(
          phone * AppListing.shadeWidth,
          AppListing.shadeHeight * size,
        );
        return Stack(
          children: [
            Positioned(
              left: area.width / 2 - radius,
              top: AppListing.lightAt * size - radius,
              width: radius * 2,
              height: radius * 2,
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: AppListing.light),
              ),
            ),
            Positioned(
              left: (area.width - shade.width) / 2,
              top: stand.bottom - shade.height / 2,
              width: shade.width,
              height: shade.height,
              child: CustomPaint(
                painter: _FootShade(AppListing.footShade(context.colors)),
              ),
            ),
            Positioned.fromRect(
              rect: place,
              child: _image(BoxFit.fill, place.width),
            ),
          ],
        );
      },
    );
  }

  /// Where the phone stands: in the middle, clear of the buttons over it and of
  /// the dots under it.
  Rect _stand(BuildContext context, Size area) {
    final size = area.height / AppListing.stage;
    var foot = AppListing.phoneFoot * size;
    if (widget.aboveDots && foot < AppListing.phoneFootDots) {
      foot = AppListing.phoneFootDots;
    }
    final free =
        MediaQuery.paddingOf(context).top +
        (SheetScaffold.barHeightOf(context) + AppListing.barDisc) / 2 +
        AppListing.phoneTop;
    final bottom = area.height - foot;
    final top = bottom - AppListing.phone * size;
    return Rect.fromLTRB(
      AppListing.phoneSide,
      top < free ? free : top,
      area.width - AppListing.phoneSide,
      bottom,
    );
  }
}

/// What a phone standing on the blue leaves under it.
class _FootShade extends CustomPainter {
  final Color color;

  const _FootShade(this.color);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawOval(
    Offset.zero & size,
    Paint()
      ..color = color
      ..maskFilter = const MaskFilter.blur(
        BlurStyle.normal,
        AppListing.shadeBlur,
      ),
  );

  @override
  bool shouldRepaint(_FootShade old) => old.color != color;
}

/// An ad without a photo, or with one that cannot be read: a drawn phone on the
/// blue.
class _NoPhoto extends StatelessWidget {
  const _NoPhoto();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Padding(
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top,
        bottom: AppListing.overlap,
      ),
      child: Center(
        child: PhoneMock(
          height: AppListing.noPhoto * box.maxHeight / AppListing.stage,
        ),
      ),
    ),
  );
}

class _Dots extends StatelessWidget {
  final int count;
  final int open;

  const _Dots({required this.count, required this.open});

  @override
  Widget build(BuildContext context) => Container(
    padding: AppListing.dotsPad,
    decoration: const BoxDecoration(
      color: AppListing.dotsGround,
      borderRadius: AppRadius.chipR,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: AppMotion.of(context, AppListing.bar),
            margin: const EdgeInsets.symmetric(horizontal: AppListing.dotSide),
            width: i == open ? AppListing.dotOpen : AppListing.dot,
            height: AppListing.dot,
            decoration: BoxDecoration(
              color: i == open
                  ? context.market.mark
                  : AppListing.dotRest(context.colors),
              borderRadius: AppListing.dotR,
            ),
          ),
      ],
    ),
  );
}

class PhotoViewerScreen extends StatelessWidget {
  final List<String> urls;
  final int initial;

  const PhotoViewerScreen({
    super.key,
    required this.urls,
    required this.initial,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colors.textPrimary,
    body: Stack(
      children: [
        PageView.builder(
          controller: PageController(initialPage: initial),
          itemCount: urls.length,
          itemBuilder: (_, i) => InteractiveViewer(
            child: Center(
              child: Image(image: CachedNetworkImageProvider(urls[i])),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 12,
          left: 20,
          child: CircleIconButton(
            Icons.close,
            dark: true,
            tooltip: 'Close photo',
            onTap: () => Navigator.pop(context),
          ),
        ),
      ],
    ),
  );
}
