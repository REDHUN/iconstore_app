import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../../screens/shop/models/home_layout_model.dart';
import '../../../theme/theme.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The picture and the animation the shop has put behind the app's tabs.
///
/// Both come from Odoo with the header ([AppHeaderModel]). Both were drawn for a
/// screen 412 wide with the tabs 44 from the top; here they are scaled to the
/// screen there is and moved so that those two places meet. Neither takes a tap,
/// neither is read out, and when either is missing the header is whole without
/// it.
/// ─────────────────────────────────────────────────────────────────────────────

/// How [header] is drawn, or null for the app's own look.
///
/// A colour that is missing or cannot be read is replaced by one of the app's:
/// those behind the header here, those of the words and icons where they are
/// drawn ([MastheadColors.wearing]).
HeaderLook? headerLookOf(AppHeaderModel? header, AppColors colors) {
  if (header == null) return null;
  final light = header.isLight;
  final top = light ? AppPalette.headerVeilTop : AppMasthead.behindTabs(colors);
  final bottom = light ? AppPalette.headerVeilTop : colors.surfaceInverse;
  return HeaderLook(
    light: light,
    top: AppPalette.fromHex(header.topColor, top),
    bottom: AppPalette.fromHex(header.bottomColor, bottom),
    text: AppPalette.tryHex(header.textColor),
    selectedText: AppPalette.tryHex(header.selectedTextColor),
    icon: AppPalette.tryHex(header.iconColor),
    highlight: AppPalette.tryHex(header.highlightColor),
    picture: header.imageUrl,
    animation: header.animationUrl,
  );
}

/// The picture, over the header's colours and behind everything else.
///
/// Give it the top of the screen to start from. Its foot is faded once, into the
/// kept copy, rather than with a mask on every frame of a scroll.
class HeaderPicture extends StatefulWidget {
  /// Null for none, and so is a look with no picture; the one that was there
  /// fades away.
  final HeaderLook? look;

  /// Where the tabs start, and where the header's colours end, from the top of
  /// this box.
  final double tabsTop;
  final double skyEnd;

  const HeaderPicture({
    super.key,
    required this.look,
    required this.tabsTop,
    required this.skyEnd,
  });

  String? get url => look?.picture;

  @override
  State<HeaderPicture> createState() => _HeaderPictureState();
}

class _HeaderPictureState extends State<HeaderPicture>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade;
  ui.Image? _from;
  ui.Image? _to;
  String? _wanted;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(vsync: this, value: 1);
    // Already kept: drawn at once. This is what keeps the top of the screen
    // still when the shopper goes from the Store to Marketplace.
    _wanted = widget.url;
    _to = _Faded.ready(widget.url);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(HeaderPicture old) {
    super.didUpdateWidget(old);
    _follow();
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  Future<void> _follow() async {
    final url = widget.url;
    // The same one again is only asked for if it did not arrive the last time.
    if (url == _wanted && (url == null || _to != null || _loading)) return;
    _wanted = url;
    final duration = AppMotion.of(context, AppMotion.screen);

    // Until the next one is here the old one stays, so there is never a flash
    // of bare colour between the two.
    ui.Image? next = _Faded.ready(url);
    if (url != null && next == null) {
      _loading = true;
      next = await _Faded.of(url);
      if (!mounted || url != _wanted) return;
      _loading = false;
    }
    if (next == _to) return;
    setState(() {
      _from = _to;
      _to = next;
    });
    _fade.duration = duration;
    unawaited(_fade.forward(from: 0));
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      // Its own layer: scrolling moves it, and does not draw it again.
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _PicturePainter(
            from: _from,
            to: _to,
            fade: _fade,
            look: widget.look,
            tabsTop: widget.tabsTop,
            skyEnd: widget.skyEnd,
          ),
        ),
      ),
    ),
  );
}

class _PicturePainter extends CustomPainter {
  final ui.Image? from;
  final ui.Image? to;
  final Animation<double> fade;
  final HeaderLook? look;
  final double tabsTop;
  final double skyEnd;

  _PicturePainter({
    required this.from,
    required this.to,
    required this.fade,
    required this.look,
    required this.tabsTop,
    required this.skyEnd,
  }) : super(repaint: fade);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / AppMasthead.artWidth;
    final box = Rect.fromLTWH(
      0,
      tabsTop - AppMasthead.artTabs * scale,
      size.width,
      AppMasthead.pictureHeight * scale,
    );
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    _draw(canvas, box, from, 1 - fade.value);
    _draw(canvas, box, to, fade.value);
    // A status bar taller than the drawing leaves a strip above it. Its edge is
    // softened, or the picture would start with a line across the screen.
    if (box.top > 0 && look != null && (from != null || to != null)) {
      final edge = Rect.fromLTWH(0, box.top, size.width, box.top);
      final above = look!.skyAt(box.top, end: skyEnd);
      canvas.drawRect(
        edge,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [above, above.withValues(alpha: 0)],
          ).createShader(edge),
      );
    }
    canvas.restore();
  }

  void _draw(Canvas canvas, Rect box, ui.Image? image, double strength) {
    if (image == null || strength <= 0) return;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      box,
      Paint()
        ..color = AppPalette.white.withValues(alpha: strength)
        ..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_PicturePainter old) =>
      old.from != from ||
      old.to != to ||
      old.look != look ||
      old.tabsTop != tabsTop ||
      old.skyEnd != skyEnd;
}

/// The pictures with their feet already faded. The file itself is kept on the
/// phone by the same cache as every other picture in the app.
class _Faded {
  const _Faded._();

  /// One for each condition tab.
  static const _limit = 2;

  static final _ready = <String, ui.Image>{};
  static final _coming = <String, Future<ui.Image?>>{};

  static ui.Image? ready(String? url) => _ready[url];

  static Future<ui.Image?> of(String url) => _coming.putIfAbsent(url, () async {
    try {
      final image = await _make(url);
      if (image != null) {
        _ready[url] = image;
        if (_ready.length > _limit) _ready.remove(_ready.keys.first);
      }
      return image;
    } catch (_) {
      return null;
    } finally {
      unawaited(_coming.remove(url));
    }
  });

  static Future<ui.Image?> _make(String url) async {
    final info = await _load(HeaderArt.picture(url));
    if (info == null) return null;
    final image = info.image;
    final box =
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble());
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..saveLayer(box, Paint())
      ..drawImage(image, Offset.zero, Paint())
      ..drawRect(
        box,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [1 - AppMasthead.pictureFade, 1],
            colors: [AppPalette.white, AppPalette.white.withValues(alpha: 0)],
          ).createShader(box),
      )
      ..restore();
    final drawing = recorder.endRecording();
    try {
      return await drawing.toImage(image.width, image.height);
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

/// The animation, over the folder's panel and under the words on it.
///
/// Give it to [IconServiceTabs.between]: its box is the tabs and the panel, so
/// the tabs start at its top. It reaches above that box and is cut off [foot]
/// from the bottom of it, at the end of the search field: nothing may move round
/// the phone cards.
///
/// It leaves the tree with the tabs when the page is scrolled, and rests with
/// [TickerMode] under another tab or another screen, and with the app in the
/// background.
class HeaderAnimation extends StatefulWidget {
  final String? url;
  final double foot;

  const HeaderAnimation({super.key, required this.url, required this.foot});

  @override
  State<HeaderAnimation> createState() => _HeaderAnimationState();
}

class _HeaderAnimationState extends State<HeaderAnimation> {
  String? _wanted;
  LottieComposition? _drawing;

  @override
  void initState() {
    super.initState();
    _wanted = widget.url;
    _drawing = HeaderArt._ready[widget.url];
    if (_drawing == null) unawaited(_load());
  }

  @override
  void didUpdateWidget(HeaderAnimation old) {
    super.didUpdateWidget(old);
    if (old.url == widget.url) return;
    _wanted = widget.url;
    _drawing = HeaderArt._ready[widget.url];
    if (_drawing == null) unawaited(_load());
  }

  Future<void> _load() async {
    final url = widget.url;
    if (url == null) return;
    final drawing = await HeaderArt._animation(url);
    if (!mounted || url != _wanted || drawing == null) return;
    setState(() => _drawing = drawing);
  }

  @override
  Widget build(BuildContext context) {
    final tooLarge =
        AppMasthead.scaleOf(context) > AppMasthead.animationTextScale;
    final drawing = tooLarge ? null : _drawing;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: ClipRect(
          clipper: _AboveFoot(widget.foot),
          child: LayoutBuilder(
            builder: (context, box) {
              final scale = box.maxWidth / AppMasthead.artWidth;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    top: -AppMasthead.artTabs * scale,
                    left: 0,
                    right: 0,
                    height: AppMasthead.animationHeight * scale,
                    child: AnimatedSwitcher(
                      duration: AppMotion.of(context, AppMotion.screen),
                      child: drawing == null
                          ? const SizedBox.expand()
                          : RepaintBoundary(
                              key: ObjectKey(drawing),
                              child: Lottie(
                                composition: drawing,
                                // Still, it rests on its first frame.
                                animate: AppMotion.loopsEnabled(context),
                                width: double.infinity,
                                height: double.infinity,
                                fit: BoxFit.fill,
                              ),
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AboveFoot extends CustomClipper<Rect> {
  final double foot;
  const _AboveFoot(this.foot);

  @override
  Rect getClip(Size size) => Rect.fromLTRB(
    0,
    -size.height,
    size.width,
    (size.height - foot).clamp(0.0, size.height),
  );

  @override
  bool shouldReclip(_AboveFoot old) => old.foot != foot;
}

/// Where the two files come from. Both are kept on the phone, so the next time
/// the header is there at once, and it is there without internet. Their
/// addresses change with their contents, so a kept one is never out of date.
class HeaderArt {
  const HeaderArt._();

  /// A larger animation costs more than it is worth on a slow phone.
  static const animationLimit = 300 * 1024;

  /// Set by a test, which has no internet.
  @visibleForTesting
  static ImageProvider Function(String url) picture = keptPicture;
  @visibleForTesting
  static Future<Uint8List> Function(String url) file = keptFile;

  static ImageProvider keptPicture(String url) =>
      CachedNetworkImageProvider(url);

  static Future<Uint8List> keptFile(String url) async {
    final files = CachedNetworkImageProvider.defaultCacheManager;
    final kept = await files.getFileFromCache(url);
    final file = kept?.file ?? (await files.downloadFile(url)).file;
    if (await file.length() > animationLimit) return Uint8List(0);
    return file.readAsBytes();
  }

  static final _ready = <String, LottieComposition>{};
  static final _coming = <String, Future<LottieComposition?>>{};

  /// Null when it is too large, did not arrive or cannot be read. Nothing is
  /// said about it on the screen: it is only decoration.
  static Future<LottieComposition?> _animation(String url) =>
      _coming.putIfAbsent(url, () async {
        try {
          final bytes = await file(url);
          if (bytes.isEmpty || bytes.length > animationLimit) return null;
          final drawing = await MemoryLottie(
            bytes,
            // Reading one takes longer than a frame.
            backgroundLoading: true,
          ).load();
          _ready[url] = drawing;
          // One for each condition tab.
          if (_ready.length > 2) _ready.remove(_ready.keys.first);
          return drawing;
        } catch (e) {
          if (kDebugMode) debugPrint('Header animation left out: $e');
          return null;
        } finally {
          unawaited(_coming.remove(url));
        }
      });

  /// Forgets what has been read, for a test.
  @visibleForTesting
  static void reset() {
    _ready.clear();
    _coming.clear();
    _Faded._ready.clear();
    _Faded._coming.clear();
    picture = keptPicture;
    file = keptFile;
  }
}
