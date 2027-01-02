import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_pressable.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// A white surface with a hairline edge.
///
/// This is how the whole app separates one thing from another: a one-pixel
/// border and the space around it. There is no shadow anywhere in iCON, so a
/// card that wanted to lift off the page has to settle for being outlined.
/// ─────────────────────────────────────────────────────────────────────────────
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;

  /// Off for a card that sits inside another outlined surface, where a second
  /// hairline would read as a double rule.
  final bool bordered;

  /// Draws the border as a dash. For a surface the store does not stock yet —
  /// "Pre-Owned, coming soon". Dashed rather than greyed because grey alone
  /// says "disabled", and this is not disabled: it is a category worth showing
  /// rather than hiding.
  final bool dashed;

  /// The colour of that dash, where it is not [AppColors.borderStrong].
  final Color? dashColor;

  /// A fill other than [AppColors.surface]: [AppColors.surfaceMuted] for an
  /// inert panel, [AppColors.surfaceInverse] for a hero or a Flash Sale strip.
  final Color? color;

  final VoidCallback? onTap;
  final String? semanticLabel;
  final Clip clipBehavior;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = AppRadius.card,
    this.bordered = true,
    this.dashed = false,
    this.dashColor,
    this.color,
    this.onTap,
    this.semanticLabel,
    this.clipBehavior = Clip.antiAlias,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final surface = DecoratedBox(
      decoration: dashed
          ? ShapeDecoration(
              color: color ?? colors.surface,
              shape: _DashedRoundedBorder(
                color: dashColor ?? colors.borderStrong,
                radius: radius,
              ),
            )
          : BoxDecoration(
              color: color ?? colors.surface,
              borderRadius: BorderRadius.circular(radius),
              border: bordered
                  ? Border.all(
                      color: colors.borderHairline,
                      width: AppSize.hairline,
                    )
                  : null,
            ),
      child: ClipRRect(
        // Inset by the hairline so the clip does not eat the border it sits on.
        borderRadius: BorderRadius.circular(radius - AppSize.hairline),
        clipBehavior: clipBehavior,
        child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
      ),
    );

    if (onTap == null) return surface;
    return AppPressableCard(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: surface,
    );
  }
}

/// A card-sized press: a gentler scale than a chip's, because a large surface
/// travelling 3% reads as a lurch.
class AppPressableCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;

  const AppPressableCard({
    super.key,
    required this.child,
    this.onTap,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onTap,
    scale: 0.985,
    semanticLabel: semanticLabel,
    enforceMinTap: false,
    child: child,
  );
}

/// ─────────────────────────────────────────────────────────────────────────────
/// The panel a product photograph sits in.
///
/// Phones are shot on white, so the panel is white too and the hairline is what
/// tells you where the photo ends. The panel keeps its aspect whatever the
/// image does, so photos stay the same size down a row even when one of them is
/// missing or still loading — the one thing a grid cannot forgive.
/// ─────────────────────────────────────────────────────────────────────────────
class AppImagePanel extends StatelessWidget {
  final String? url;
  final double? height;
  final double aspectRatio;
  final BoxFit fit;
  final double radius;
  final bool bordered;

  /// Between the photo and the edge of the panel.
  final EdgeInsetsGeometry inset;

  /// Shown in place of the photo when [url] is empty or fails. The catalogue
  /// does ship phones with no shot yet, and "Image coming soon" is the honest
  /// answer — an empty frame reads as a broken app.
  final String emptyLabel;

  final Object? heroTag;

  const AppImagePanel({
    super.key,
    required this.url,
    this.height,
    this.aspectRatio = 1,
    this.fit = BoxFit.contain,
    this.radius = AppRadius.card,
    this.bordered = true,
    this.inset = const EdgeInsets.all(AppSpacing.s8),
    this.emptyLabel = 'Image coming soon',
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasUrl = (url ?? '').trim().isNotEmpty;

    Widget content = hasUrl
        ? _Photo(url: url!, fit: fit, colors: colors, emptyLabel: emptyLabel)
        : _Empty(label: emptyLabel);

    if (heroTag != null) {
      content = Hero(tag: heroTag!, child: content);
    }

    final panel = AppCard(
      radius: radius,
      bordered: bordered,
      child: fit == BoxFit.cover
          ? ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: SizedBox.expand(child: content),
            )
          : Padding(
              padding: inset,
              child: SizedBox.expand(child: content),
            ),
    );

    if (height != null) return SizedBox(height: height, child: panel);
    return AspectRatio(aspectRatio: aspectRatio, child: panel);
  }
}

/// The photograph itself, decoded no larger than the panel it is drawn in.
///
/// This used to be a bare `Image.network` with no decode budget. The catalogue
/// ships product shots at up to 2000px square; a two-column grid tile is about
/// 170dp wide, so decoded whole each tile held roughly 16MB of bitmap to show
/// what fits in about 1MB, and a screen of eight cards asked for over 100MB.
/// [ResizeImage] decodes to the panel's own width in device pixels instead,
/// which is the only size that can be seen. The budget is read from the layout
/// rather than guessed, so one widget is cheap in a grid tile and
/// full-resolution in a hero.
///
/// The provider is still [NetworkImage], so this has Flutter's in-memory cache
/// but no disk cache: a cold start re-fetches the catalogue's artwork. The
/// legacy [IconNetworkImage] uses `CachedNetworkImageProvider` and does keep
/// it. Moving this one over is worth doing and is deliberately not done here —
/// `flutter_cache_manager` brings its own HTTP client and ignores the
/// `HttpOverrides` the golden harness installs, so every golden with a photo
/// in it would silently become a picture of the empty state. That swap needs
/// harness work first.
class _Photo extends StatelessWidget {
  final String url;
  final BoxFit fit;
  final AppColors colors;
  final String emptyLabel;

  const _Photo({
    required this.url,
    required this.fit,
    required this.colors,
    required this.emptyLabel,
  });

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        // Unbounded in a Hero mid-flight, and zero for a frame before the
        // panel has been laid out. Both mean "no budget to set yet": decode
        // whole rather than commit to a size the panel is about to contradict,
        // since a cache entry keyed to the wrong width would be re-decoded.
        final width = box.maxWidth;
        final cacheWidth = (width.isFinite && width > 0)
            ? (width * dpr).round()
            : null;
        return Image(
          image: ResizeImage.resizeIfNeeded(
            cacheWidth,
            null,
            NetworkImage(url),
          ),
          fit: fit,
          // Downscaled bitmaps alias badly at `low` on a photograph of a
          // phone, where the edges are long and nearly straight.
          filterQuality: FilterQuality.medium,
          loadingBuilder: (context, child, progress) =>
              progress == null ? child : _Skeleton(colors: colors),
          errorBuilder: (context, _, _) => _Empty(label: emptyLabel),
        );
      },
    );
  }
}

class _Skeleton extends StatelessWidget {
  final AppColors colors;
  const _Skeleton({required this.colors});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: colors.shimmerBase,
      borderRadius: AppRadius.smallR,
    ),
    child: const SizedBox.expand(),
  );
}

class _Empty extends StatelessWidget {
  final String label;
  const _Empty({required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final words = label.trim();

    // The placeholder has to survive every size the panel is used at — a
    // 300 dp hero and a 28 dp thumbnail in a shortcut pill. Below the room
    // for a glyph and a line of type it drops the words, and below the room
    // for the glyph it draws nothing at all: a tile with a stripe of
    // overflow warning across it is worse than an empty tile.
    return LayoutBuilder(
      builder: (context, constraints) {
        final style = context.text.caption;
        final line =
            MediaQuery.textScalerOf(context).scale(style.fontSize!) *
            (style.height ?? 1.2);
        final h = constraints.maxHeight;
        if (h < AppSize.iconLg) return const SizedBox.expand();

        final glyph = Icon(
          Icons.smartphone_rounded,
          size: AppSize.iconLg,
          color: colors.borderStrong,
        );
        if (words.isEmpty || h < AppSize.iconLg + AppSpacing.s4 + line) {
          return Center(child: glyph);
        }

        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              glyph,
              const SizedBox(height: AppSpacing.s4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
                child: Text(
                  words,
                  textAlign: TextAlign.center,
                  maxLines: h < AppSize.iconLg + AppSpacing.s4 + line * 2
                      ? 1
                      : 2,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A rounded-rectangle outline drawn as a dash.
///
/// The chip has its own stadium version; this is the card-shaped one. Both
/// take [AppColors.borderStrong], so a dashed edge is one weight heavier than
/// a hairline and reads as deliberate rather than as a rendering fault.
class _DashedRoundedBorder extends OutlinedBorder {
  final Color color;
  final double radius;

  const _DashedRoundedBorder({required this.color, required this.radius})
    : super(side: BorderSide.none);

  static const _dash = 5.0;
  static const _gap = 4.0;

  RRect _rrect(Rect rect) =>
      RRect.fromRectAndRadius(rect, Radius.circular(radius));

  @override
  OutlinedBorder copyWith({BorderSide? side}) =>
      _DashedRoundedBorder(color: color, radius: radius);

  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.all(AppSize.hairline);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rrect(rect.deflate(AppSize.hairline)));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rrect(rect));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSize.hairline;

    final path = Path()..addRRect(_rrect(rect.deflate(AppSize.hairline / 2)));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + _dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + _gap;
      }
    }
  }

  @override
  ShapeBorder scale(double t) =>
      _DashedRoundedBorder(color: color, radius: radius * t);
}
