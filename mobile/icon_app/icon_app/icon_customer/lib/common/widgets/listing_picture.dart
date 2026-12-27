import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'common.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The photo of an ad, on the pale ground at the top of its card.
///
/// Two kinds of picture arrive here. A seller's own photo has a room behind the
/// phone and fills the whole area. A picture from the catalogue has a clear
/// ground, and filling the area with it would cut the phone off: that one is
/// shown whole, standing just above the foot.
///
/// The server does not say which is which, so the picture itself is asked: its
/// four corners are clear in the second kind and never in the first. Any doubt —
/// it cannot be read, or one corner is not clear — means it fills the area.
/// ─────────────────────────────────────────────────────────────────────────────
class ListingPicture extends StatefulWidget {
  final String? url;

  /// A phone shown whole stands in the middle and not at the foot.
  final bool centred;

  /// The ground behind it, where it is not the one of the Marketplace.
  final Gradient? ground;

  const ListingPicture(
    this.url, {
    super.key,
    this.centred = false,
    this.ground,
  });

  /// Where a picture comes from. A test, which has no internet, sets another.
  static ImageProvider Function(String url) picture = kept;

  static ImageProvider kept(String url) => CachedNetworkImageProvider(url);

  static final _shapes = <String, PictureShape>{};

  /// What kind of picture is at [url], or null when it cannot be read. Kept once
  /// it is known.
  static Future<PictureShape?> shapeOf(String url) async {
    final known = _shapes[url];
    if (known != null) return known;
    final shape = await _readShape(picture(url));
    // Not kept when it could not be read: the next time it may.
    if (shape != null) _shapes[url] = shape;
    return shape;
  }

  /// The answer of [shapeOf], when it has been given before.
  static PictureShape? knownShape(String url) => _shapes[url];

  @visibleForTesting
  static void reset() {
    _shapes.clear();
    picture = kept;
  }

  @override
  State<ListingPicture> createState() => _ListingPictureState();
}

/// What is known of a picture before it is drawn.
@immutable
class PictureShape {
  /// Whether its ground is clear.
  final bool clear;

  /// Its width against its height.
  final double aspect;

  /// Where the phone is on it, as parts of its width and height. The files have
  /// clear room round the phone, more of it in one than in another; measured
  /// from here every phone comes out the same height.
  final Rect phone;

  const PictureShape({
    required this.clear,
    required this.aspect,
    this.phone = const Rect.fromLTWH(0, 0, 1, 1),
  });

  static const photo = PictureShape(clear: false, aspect: 1);

  /// Where the whole picture has to be drawn for the phone on it to fill the
  /// height of [box], or its width if that comes first, standing on its foot.
  Rect placeIn(Rect box) {
    final wide = phone.width * aspect;
    final height = math.min(box.height / phone.height, box.width / wide);
    final width = height * aspect;
    return Rect.fromLTWH(
      box.center.dx - phone.center.dx * width,
      box.bottom - phone.bottom * height,
      width,
      height,
    );
  }
}

class _ListingPictureState extends State<ListingPicture> {
  /// Null until it is known; the ground alone is shown until then, so that a
  /// picture never changes size in front of the buyer.
  PictureShape? _shape;

  String get _url => (widget.url ?? '').trim();

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(ListingPicture old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _ask();
  }

  void _ask() {
    final url = _url;
    _shape = ListingPicture._shapes[url];
    if (_shape != null || url.isEmpty) return;
    unawaited(
      ListingPicture.shapeOf(url).then((shape) {
        if (mounted && _url == url) {
          setState(() => _shape = shape ?? PictureShape.photo);
        }
      }),
    );
  }

  Widget _image(BuildContext context, BoxFit fit, double width) => Image(
    image: ResizeImage(
      ListingPicture.picture(_url),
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
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: widget.ground ?? context.market.photoGround,
      ),
      child: _url.isEmpty
          ? const _NoPhoto()
          : shape == null
          ? const SizedBox.expand()
          : LayoutBuilder(
              builder: (context, box) {
                if (!shape.clear) {
                  return SizedBox.expand(
                    child: _image(
                      context,
                      BoxFit.cover,
                      box.maxWidth * AppMarket.photoRead,
                    ),
                  );
                }
                // The same share of the area wherever this is drawn.
                final share = box.maxHeight / AppMarket.photo;
                final height = AppMarket.cutout * share;
                final foot = widget.centred
                    ? (box.maxHeight - height) / 2
                    : AppMarket.cutoutFoot * share;
                final place = shape.placeIn(
                  Rect.fromLTWH(
                    AppMarket.cutoutFoot,
                    box.maxHeight - foot - height,
                    box.maxWidth - AppMarket.cutoutFoot * 2,
                    height,
                  ),
                );
                return Stack(
                  children: [
                    Positioned.fromRect(
                      rect: place,
                      child: _image(context, BoxFit.fill, place.width),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _NoPhoto extends StatelessWidget {
  const _NoPhoto();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) => Center(
      child: PhoneMock(height: (box.maxHeight * 0.6).clamp(24.0, 160.0)),
    ),
  );
}

/// [picture] read [width] wide, or null when it cannot be. Whoever asks for it
/// lets go of it.
Future<ui.Image?> readPicture(ImageProvider picture, {required int width}) {
  final done = Completer<ui.Image?>();
  final stream = ResizeImage(
    picture,
    width: width,
  ).resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      if (!done.isCompleted) done.complete(info.image.clone());
      info.dispose();
      stream.removeListener(listener);
    },
    onError: (_, _) {
      if (!done.isCompleted) done.complete(null);
      stream.removeListener(listener);
    },
  );
  stream.addListener(listener);
  return done.future;
}

/// Where there is something on a picture of [w] by [h] points, as parts of its
/// width and height. Null when every point of it is [empty].
Rect? drawnPart(int w, int h, bool Function(int x, int y) empty) {
  var (left, top, right, bottom) = (w, h, -1, -1);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (empty(x, y)) continue;
      left = math.min(left, x);
      right = math.max(right, x);
      top = math.min(top, y);
      bottom = math.max(bottom, y);
    }
  }
  if (right < 0) return null;
  return Rect.fromLTRB(left / w, top / h, (right + 1) / w, (bottom + 1) / h);
}

/// Looks at [picture], read very small: the answer is needed for every ad that is
/// scrolled past.
Future<PictureShape?> _readShape(ImageProvider picture) async {
  final image = await readPicture(picture, width: AppMarket.clearProbe);
  if (image == null) return null;
  try {
    final data = await image.toByteData();
    if (data == null) return null;
    final (w, h) = (image.width, image.height);
    bool clear(int x, int y) => data.getUint8((y * w + x) * 4 + 3) < 8;
    final aspect = w / h;
    if (!(clear(0, 0) &&
        clear(w - 1, 0) &&
        clear(0, h - 1) &&
        clear(w - 1, h - 1))) {
      return PictureShape(clear: false, aspect: aspect);
    }
    final phone = drawnPart(w, h, clear);
    // Nothing on it at all.
    if (phone == null) return PictureShape(clear: false, aspect: aspect);
    return PictureShape(clear: true, aspect: aspect, phone: phone);
  } catch (_) {
    return null;
  } finally {
    image.dispose();
  }
}
