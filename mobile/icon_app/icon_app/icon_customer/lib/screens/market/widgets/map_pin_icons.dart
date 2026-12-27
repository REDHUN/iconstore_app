import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../common/widgets/listing_picture.dart';
import '../../../theme/theme.dart';
import 'map_pins.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The pictures of the pins, drawn once and kept.
///
/// The map takes a picture for a pin and not a widget. Each pin has two, the
/// ordinary one and the chosen one, and both are made as soon as the pin is
/// there, so that choosing it and moving the map cost nothing. A pin is drawn at
/// once with a small phone in place of its photo, and again when the photo comes.
/// ─────────────────────────────────────────────────────────────────────────────
class MapPinIcons {
  final TextStyle words;
  final MarketColors colors;

  /// Pixels to a point, and how much larger the phone's text size makes a pin.
  final double pixels;
  final double scale;

  /// Called when more of them are ready.
  final VoidCallback onReady;

  MapPinIcons({
    required this.words,
    required this.colors,
    required this.pixels,
    required this.scale,
    required this.onReady,
  });

  final _ready = <String, BitmapDescriptor>{};

  /// The last picture shown of each pin, for as long as the one with its photo
  /// is still being drawn.
  final _shown = <String, BitmapDescriptor>{};
  final _coming = <String>{};
  final _photos = <String, _Photo?>{};
  bool _gone = false;

  void dispose() {
    _gone = true;
    for (final photo in _photos.values) {
      photo?.image.dispose();
    }
    _photos.clear();
  }

  /// How large a pin is on the map with the chosen one's extra size, so that
  /// choosing a pin never lays it over the next.
  Size sizeOf(MapPin pin) =>
      Size(_width(pin), AppMarket.pin + AppMarket.pinPoint) *
      (scale * AppMarket.pinChosen);

  /// Where the point of the pin is on its picture.
  static const anchor = Offset(
    0.5,
    (AppMarket.pinShadow + AppMarket.pin + AppMarket.pinPoint) / _height,
  );
  static const _height =
      AppMarket.pin + AppMarket.pinPoint + AppMarket.pinShadow * 2;

  static final _measured = <(String, double?), double>{};

  double _width(MapPin pin) {
    final text = _measured.putIfAbsent((pin.label, words.fontSize), () {
      final painter = _text(pin.label, words);
      final width = painter.width;
      painter.dispose();
      return width;
    });
    return AppMarket.pinPhotoAt +
        AppMarket.pinPhoto +
        (pin.group ? AppMarket.pinSecond : 0) +
        AppMarket.pinGap +
        text +
        AppMarket.pinEnd;
  }

  static TextPainter _text(String words, TextStyle style) => TextPainter(
    text: TextSpan(text: words, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  List<String> _urls(MapPin pin) => [for (final p in pin.phones.take(2)) p.url];

  String _key(MapPin pin, bool chosen) => [
    pin.label,
    chosen,
    for (final url in _urls(pin)) _photos[url] == null ? '' : url,
  ].join('|');

  /// The picture of [pin], or null in the moment before the first one is drawn.
  BitmapDescriptor? of(MapPin pin, {required bool chosen}) {
    final name = [pin.label, chosen, ..._urls(pin)].join('|');
    final icon = _ready[_key(pin, chosen)];
    if (icon != null) _shown[name] = icon;
    return icon ?? _shown[name];
  }

  Future<void> prepare(List<MapPin> pins) async {
    final urls = {
      for (final pin in pins)
        for (final url in _urls(pin))
          if (url.isNotEmpty && !_photos.containsKey(url)) url,
    };
    // Asked for only once, also when it does not come.
    for (final url in urls) {
      _photos[url] = null;
    }
    await _draw(pins);
    // Each as soon as it is there: one slow photo keeps no other waiting.
    await Future.wait([
      for (final url in urls)
        _load(url).then(
          (_) => _draw([
            for (final pin in pins)
              if (_urls(pin).contains(url)) pin,
          ]),
        ),
    ]);
  }

  Future<void> _load(String url) async {
    final shape = await ListingPicture.shapeOf(url);
    if (shape == null || _gone) return;
    final image = await readPicture(
      ListingPicture.picture(url),
      width: (AppMarket.pinPhoto * 1.5 * AppMarket.pinChosen * scale * pixels)
          .round(),
    );
    if (image == null) return;
    if (_gone) {
      image.dispose();
      return;
    }
    _photos[url] = (image: image, shape: shape);
  }

  Future<void> _draw(List<MapPin> pins) async {
    var more = false;
    for (final pin in pins) {
      for (final chosen in [false, true]) {
        final key = _key(pin, chosen);
        if (_gone || _ready.containsKey(key) || !_coming.add(key)) continue;
        final icon = await _make(pin, chosen);
        _coming.remove(key);
        if (icon == null) continue;
        _ready[key] = icon;
        more = true;
      }
    }
    if (more && !_gone) onReady();
  }

  Future<BitmapDescriptor?> _make(MapPin pin, bool chosen) async {
    final zoom = pixels * scale * (chosen ? AppMarket.pinChosen : 1);
    final width = _width(pin);
    final size = Size(width + AppMarket.pinShadow * 2, _height) * zoom;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(zoom)
      ..translate(AppMarket.pinShadow, AppMarket.pinShadow);
    _paint(canvas, pin, width, chosen);
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(
        size.width.ceil(),
        size.height.ceil(),
      );
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) return null;
      return BitmapDescriptor.bytes(
        Uint8List.view(data.buffer),
        imagePixelRatio: pixels,
      );
    } catch (_) {
      return null;
    } finally {
      picture.dispose();
    }
  }

  void _paint(Canvas canvas, MapPin pin, double width, bool chosen) {
    const height = AppMarket.pin;
    final body = chosen ? colors.fill : AppPalette.white;
    final middle = width / 2;
    final shape = Path.combine(
      PathOperation.union,
      Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, width, height),
          const Radius.circular(height / 2),
        ),
      ),
      Path()
        ..moveTo(middle - AppMarket.pinPointWidth / 2, height - 1)
        ..lineTo(middle, height + AppMarket.pinPoint)
        ..lineTo(middle + AppMarket.pinPointWidth / 2, height - 1)
        ..close(),
    );
    canvas
      ..drawPath(
        shape.shift(const Offset(0, 3)),
        Paint()
          ..color = colors.pinShade
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawPath(shape, Paint()..color = body);

    final urls = _urls(pin);
    for (var i = 0; i < urls.length; i++) {
      final box = Rect.fromLTWH(
        AppMarket.pinPhotoAt + AppMarket.pinSecond * i,
        (height - AppMarket.pinPhoto) / 2,
        AppMarket.pinPhoto,
        AppMarket.pinPhoto,
      );
      if (i > 0) {
        canvas.drawOval(box.inflate(AppMarket.pinRing), Paint()..color = body);
      }
      _paintPhoto(canvas, box, _photos[urls[i]]);
    }

    final text = _text(
      pin.label,
      chosen ? words.copyWith(color: colors.onFill) : words,
    );
    text.paint(
      canvas,
      Offset(width - AppMarket.pinEnd - text.width, (height - text.height) / 2),
    );
    text.dispose();
  }

  void _paintPhoto(Canvas canvas, Rect box, _Photo? photo) {
    canvas
      ..drawOval(box, Paint()..color = colors.pinPhotoGround)
      ..save()
      ..clipPath(Path()..addOval(box));
    if (photo == null) {
      const icon = Icons.smartphone_rounded;
      final glyph = _text(
        String.fromCharCode(icon.codePoint),
        TextStyle(
          fontFamily: icon.fontFamily,
          fontSize: AppMarket.pinPhone * 0.75,
          color: colors.quiet,
        ),
      );
      glyph.paint(
        canvas,
        box.center - Offset(glyph.width / 2, glyph.height / 2),
      );
      glyph.dispose();
    } else {
      final (:image, :shape) = photo;
      final whole =
          Offset.zero & Size(image.width.toDouble(), image.height.toDouble());
      final brush = Paint()..filterQuality = FilterQuality.medium;
      if (shape.clear) {
        canvas.drawImageRect(
          image,
          whole,
          shape.placeIn(
            Rect.fromCenter(
              center: box.center,
              width: AppMarket.pinPhone,
              height: AppMarket.pinPhone,
            ),
          ),
          brush,
        );
      } else {
        final cut = applyBoxFit(BoxFit.cover, whole.size, box.size).source;
        canvas.drawImageRect(
          image,
          Alignment.center.inscribe(cut, whole),
          box,
          brush,
        );
      }
    }
    canvas.restore();
  }
}

typedef _Photo = ({ui.Image image, PictureShape shape});
