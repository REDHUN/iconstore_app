import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import 'hero_carousel.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The colour behind the whole masthead, taken from the hero picture that is
/// showing.
///
/// A live blur the size of the screen is the most expensive thing a phone can be
/// asked to draw on every frame of a scroll, so there is none. Each picture is
/// blurred **once**, on a copy about 50 pixels wide, and the result is kept.
/// What is painted is that small still image stretched over the header, which
/// costs the same as any other photograph.
///
/// The picture itself is not fetched a second time: this asks for it with the
/// same key the card does ([HeroSlide.provider]).
/// ─────────────────────────────────────────────────────────────────────────────
class HeroBackdrop extends StatefulWidget {
  final List<HeroSlide> slides;

  /// Which slide is showing.
  final ValueListenable<int> current;

  /// Where the header ends and where the title starts, measured from the top.
  /// The dark behind the text is placed by these rather than by fractions, so
  /// it is still behind the text when large type has moved it down.
  final double headerEnd;
  final double titleTop;

  /// The header Odoo has sent. Its colours take the place of the dark behind the
  /// tabs, and a light one is light behind the cards and the words as well.
  final HeaderLook? look;

  const HeroBackdrop({
    super.key,
    required this.slides,
    required this.current,
    required this.headerEnd,
    required this.titleTop,
    this.look,
  });

  @override
  State<HeroBackdrop> createState() => _HeroBackdropState();
}

class _HeroBackdropState extends State<HeroBackdrop>
    with TickerProviderStateMixin {
  late final AnimationController _fade = AnimationController(vsync: this);

  /// From one header to the other, when the condition tab changes.
  late final AnimationController _change;
  HeaderLook? _lookBefore;
  ui.Image? _from;
  ui.Image? _to;

  /// What was asked for last. A slower picture that arrives after the shopper
  /// has moved on is dropped rather than shown behind the wrong card.
  String? _wanted;

  @override
  void initState() {
    super.initState();
    _change = AnimationController(vsync: this, value: 1);
    widget.current.addListener(_follow);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(HeroBackdrop old) {
    super.didUpdateWidget(old);
    if (old.current != widget.current) {
      old.current.removeListener(_follow);
      widget.current.addListener(_follow);
    }
    if (old.look != widget.look) {
      _lookBefore = old.look;
      _change.duration = AppMotion.of(context, AppMotion.screen);
      unawaited(_change.forward(from: 0));
    }
    _follow();
  }

  @override
  void dispose() {
    widget.current.removeListener(_follow);
    _fade.dispose();
    _change.dispose();
    super.dispose();
  }

  Future<void> _follow() async {
    if (widget.slides.isEmpty) return;
    final slide = widget.slides[widget.current.value % widget.slides.length];
    if (slide.key == _wanted) return;
    _wanted = slide.key;
    final duration = AppMotion.of(context, AppMotion.heroFade);

    final glow = await _Glow.of(slide, slide.provider(context));
    if (!mounted || slide.key != _wanted) return;
    setState(() {
      _from = _to;
      _to = glow;
    });
    _fade.duration = duration;
    unawaited(_fade.forward(from: 0));
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      // Its own layer, so scrolling moves the finished picture instead of
      // painting it again.
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _BackdropPainter(
            from: _from,
            to: _to,
            fade: _fade,
            ground: context.masthead.wash,
            haze: context.masthead.haze,
            lookBefore: _lookBefore,
            look: widget.look,
            change: _change,
            headerEnd: widget.headerEnd,
            titleTop: widget.titleTop,
          ),
        ),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  final ui.Image? from;
  final ui.Image? to;
  final Animation<double> fade;

  /// Behind the picture, and all there is until one arrives.
  final Color ground;

  /// See [MastheadColors.haze].
  final double haze;

  final HeaderLook? lookBefore;
  final HeaderLook? look;
  final Animation<double> change;

  final double headerEnd;
  final double titleTop;

  _BackdropPainter({
    required this.from,
    required this.to,
    required this.fade,
    required this.ground,
    required this.haze,
    required this.lookBefore,
    required this.look,
    required this.change,
    required this.headerEnd,
    required this.titleTop,
  }) : super(repaint: Listenable.merge([fade, change]));

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.drawRect(box, Paint()..color = ground);

    // The new picture fades in over the old one at full strength. Fading both
    // would let the navy through half-way, as a dip in the light.
    final t = fade.value;
    if (t < 1) _draw(canvas, box, from, to == null ? 1 - t : 1);
    _draw(canvas, box, to, t);

    if (haze > 0) {
      canvas.drawRect(box, Paint()..color = ground.withValues(alpha: haze));
    }

    LinearGradient veil(HeaderLook? look) => AppMasthead.veil(
      headerEnd: headerEnd,
      titleTop: titleTop,
      height: size.height,
      look: look,
    );
    final changed = change.value;
    final now = changed == 1
        ? veil(look)
        : LinearGradient.lerp(veil(lookBefore), veil(look), changed)!;
    canvas.drawRect(box, Paint()..shader = now.createShader(box));
  }

  void _draw(Canvas canvas, Rect box, ui.Image? image, double strength) {
    if (image == null || strength <= 0) return;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      box,
      Paint()
        ..color = ground.withValues(alpha: strength)
        ..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.from != from ||
      old.to != to ||
      old.ground != ground ||
      old.haze != haze ||
      old.lookBefore != lookBefore ||
      old.look != look ||
      old.headerEnd != headerEnd ||
      old.titleTop != titleTop;
}

/// The small blurred copies, kept so that going round the carousel again costs
/// nothing.
class _Glow {
  const _Glow._();

  /// The masthead at one eighth of its size, and so an eighth of its blur.
  static const _shrink = 8.0;
  static const _size = Size(52, 93);

  /// Two tabs of three slides, with room to spare. Each is about 20 kB.
  static const _limit = 12;

  static final _kept = <String, Future<ui.Image?>>{};

  static Future<ui.Image?> of(HeroSlide slide, ImageProvider? picture) {
    if (picture == null) return SynchronousFuture(null);
    final kept = _kept.remove(slide.key);
    final glow = kept ?? _make(slide, picture);
    // Last used goes to the end; the oldest is at the front.
    _kept[slide.key] = glow;
    if (_kept.length > _limit) _kept.remove(_kept.keys.first);
    if (kept == null) {
      // A picture that did not arrive is asked for again next time round.
      glow.then((image) {
        if (image == null) _kept.remove(slide.key);
      });
    }
    return glow;
  }

  static Future<ui.Image?> _make(HeroSlide slide, ImageProvider picture) async {
    final ImageInfo? info = await _load(picture);
    if (info == null) return null;

    final box = Offset.zero & _size;
    // Covers the header and a little more, so that the phone is behind the text
    // and not only behind the card.
    final spread = Rect.fromCenter(
      center: box.center,
      width: box.width * AppMasthead.heroSpread,
      height: box.height * AppMasthead.heroSpread,
    );
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..saveLayer(
        box,
        Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: AppMasthead.heroBlur / _shrink,
            sigmaY: AppMasthead.heroBlur / _shrink,
            tileMode: TileMode.clamp,
          ),
      )
      ..drawRect(box, Paint()..color = slide.ground);
    paintImage(
      canvas: canvas,
      rect: spread,
      image: info.image,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
    );
    canvas.restore();
    final drawing = recorder.endRecording();
    try {
      return await drawing.toImage(_size.width.round(), _size.height.round());
    } finally {
      drawing.dispose();
      info.dispose();
    }
  }

  static Future<ImageInfo?> _load(ImageProvider picture) {
    final done = Completer<ImageInfo?>();
    final stream = picture.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        if (done.isCompleted) {
          info.dispose();
        } else {
          done.complete(info);
        }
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
}
