import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'common.dart';
import 'listing_picture.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The logo of a brand, as large to the eye as the logo beside it.
///
/// The files are squares with the logo somewhere on them. A wide one has a lot of
/// white above and below it, so files of one size give logos of many. This looks
/// once where the logo is, shows only that part, and gives each the same [area].
/// ─────────────────────────────────────────────────────────────────────────────
class BrandLogo extends StatefulWidget {
  final Map<String, dynamic> brand;

  /// How much a logo covers, and the most room it may take.
  final double area;
  final Size most;

  /// How high the file is shown when it cannot be looked at.
  final double height;

  /// What it stands on, when that is not white: the white round a logo then takes
  /// this colour.
  final Color? on;

  const BrandLogo(
    this.brand, {
    super.key,
    this.area = AppRepair.logoArea,
    this.most = AppRepair.logoMost,
    this.height = AppRepair.logoFile,
    this.on,
  });

  static final _parts = <String, LogoPart>{};

  /// Where the logo is on the file at [url], or null when that cannot be told.
  /// Kept once it is known.
  static Future<LogoPart?> partOf(String url) async {
    final known = _parts[url];
    if (known != null) return known;
    final part = await _read(ListingPicture.picture(url));
    if (part != null) _parts[url] = part;
    return part;
  }

  @visibleForTesting
  static void reset() => _parts.clear();

  @override
  State<BrandLogo> createState() => _BrandLogoState();
}

/// The part of a file that the logo is on, as parts of its width and height, and
/// how wide the file is against its height.
@immutable
class LogoPart {
  final Rect part;
  final double file;

  const LogoPart(this.part, this.file);

  double get aspect => part.width * file / part.height;

  /// How large the logo is shown.
  Size sizeFor(double area, Size most) {
    final width = math.min(
      math.sqrt(area * aspect),
      math.min(most.width, most.height * aspect),
    );
    return Size(width, width / aspect);
  }
}

class _BrandLogoState extends State<BrandLogo> {
  LogoPart? _part;

  /// The file could not be looked at, and is shown whole.
  bool _whole = false;

  String get _url => '${widget.brand['logo'] ?? ''}'.trim();

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(BrandLogo old) {
    super.didUpdateWidget(old);
    if ('${old.brand['logo'] ?? ''}'.trim() != _url) _ask();
  }

  void _ask() {
    final url = _url;
    _part = BrandLogo._parts[url];
    _whole = false;
    if (_part != null || url.isEmpty) return;
    unawaited(
      BrandLogo.partOf(url).then((part) {
        if (!mounted || _url != url) return;
        setState(() {
          _part = part;
          _whole = part == null;
        });
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_url.isEmpty) {
      final name = '${widget.brand['name'] ?? ''}';
      return Text(
        name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
        style: AppRepair.letter(context.text),
      );
    }
    if (_whole) return NetImage(_url, height: widget.height);
    final part = _part;
    if (part == null) return const SizedBox.shrink();

    final size = part.sizeFor(widget.area, widget.most);
    final file = Size(
      size.width / part.part.width,
      size.height / part.part.height,
    );
    return SizedBox.fromSize(
      size: size,
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(
              left: -part.part.left * file.width,
              top: -part.part.top * file.height,
              width: file.width,
              height: file.height,
              child: Image(
                image: ResizeImage(
                  ListingPicture.picture(_url),
                  width: (file.width * MediaQuery.devicePixelRatioOf(context))
                      .ceil(),
                ),
                fit: BoxFit.fill,
                color: widget.on,
                colorBlendMode: BlendMode.modulate,
                filterQuality: FilterQuality.medium,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
                frameBuilder: (context, child, frame, ready) => ready
                    ? child
                    : AnimatedOpacity(
                        opacity: frame == null ? 0 : 1,
                        duration: AppMotion.of(context, AppMotion.standard),
                        child: child,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<LogoPart?> _read(ImageProvider picture) async {
  final image = await readPicture(picture, width: AppRepair.logoProbe);
  if (image == null) return null;
  try {
    final data = await image.toByteData();
    if (data == null) return null;
    final (w, h) = (image.width, image.height);
    final part = drawnPart(w, h, (x, y) {
      final at = (y * w + x) * 4;
      // What the point looks like on a white card: clear and white are the same.
      final white = 255 - data.getUint8(at + 3);
      return data.getUint8(at) + white >= AppRepair.logoWhite &&
          data.getUint8(at + 1) + white >= AppRepair.logoWhite &&
          data.getUint8(at + 2) + white >= AppRepair.logoWhite;
    });
    return part == null ? null : LogoPart(part, w / h);
  } catch (_) {
    return null;
  } finally {
    image.dispose();
  }
}
