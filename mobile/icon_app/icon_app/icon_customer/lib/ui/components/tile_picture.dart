import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../theme/theme.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// A picture laid straight on a coloured tile.
///
/// Until it arrives there is nothing: the tile's own colour is already the
/// placeholder, and a grey block over it would be the only grey on the page.
/// Then it fades in. [fallback] takes its place when there is no picture or it
/// will not load.
///
/// Decoded at the width it is drawn at, and silent to a screen reader: the tile
/// says what it is.
/// ─────────────────────────────────────────────────────────────────────────────
class TilePicture extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final Widget? fallback;

  /// Drawn over the picture once it is there, and never without it: a point on
  /// a phone means nothing when the phone is missing.
  final Widget? overlay;

  /// Shown until the picture arrives, where an empty space would look broken.
  final Widget? placeholder;

  /// The width to decode at, for a picture whose box changes size while it is on
  /// show. Left out, it is the width it is drawn at.
  final double? decodeWidth;

  const TilePicture(
    this.url, {
    super.key,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.fallback,
    this.overlay,
    this.placeholder,
    this.decodeWidth,
  });

  @override
  Widget build(BuildContext context) {
    final address = (url ?? '').trim();
    final instead = fallback ?? const SizedBox.shrink();
    if (address.isEmpty) return instead;

    return LayoutBuilder(
      builder: (context, box) {
        final width = decodeWidth ?? box.maxWidth;
        final pixels = width.isFinite && width > 0
            ? (width * MediaQuery.devicePixelRatioOf(context)).round()
            : null;
        return Image(
          image: ResizeImage.resizeIfNeeded(
            pixels,
            null,
            CachedNetworkImageProvider(address),
          ),
          fit: fit,
          alignment: alignment,
          width: double.infinity,
          height: double.infinity,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => instead,
          frameBuilder: (context, child, frame, ready) {
            final arrived = ready || frame != null;
            final shown = overlay == null
                ? child
                : Stack(
                    fit: StackFit.expand,
                    children: [child, if (arrived) overlay!],
                  );
            if (ready) return shown;
            final picture = AnimatedOpacity(
              opacity: arrived ? 1 : 0,
              duration: AppMotion.of(context, AppMotion.standard),
              child: shown,
            );
            if (placeholder == null) return picture;
            return Stack(
              fit: StackFit.expand,
              children: [if (!arrived) placeholder!, picture],
            );
          },
        );
      },
    );
  }
}
