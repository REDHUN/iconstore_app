import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../theme/theme.dart';

/// Provides a shared animation clock to all [ShimmerBox] descendants.
class Shimmer extends StatefulWidget {
  final Widget child;
  const Shimmer({super.key, required this.child});

  static Animation<double>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ShimmerScope>()?.notifier;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerScope extends InheritedNotifier<Animation<double>> {
  const _ShimmerScope({
    required Animation<double> super.notifier,
    required super.child,
  });
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1350),
  );

  bool _looping = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A sweep travelling across every placeholder on the page, for as long as
    // the page takes to load, is the loudest loop in the app — so it is the
    // first one "remove animations" has to silence. The skeleton still draws:
    // the gradient parks at its midpoint, which reads as a flat soft band
    // rather than as a half-finished wipe frozen at one edge.
    //
    // TickerMode is already honoured by the controller itself, so a shimmer
    // behind another tab costs nothing; this is only about the setting.
    final shouldLoop = AppMotion.loopsEnabled(context);
    if (shouldLoop == _looping) return;
    _looping = shouldLoop;
    if (shouldLoop) {
      _ctrl.repeat();
    } else {
      _ctrl.stop();
      _ctrl.value = 0.5;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _ShimmerScope(notifier: _ctrl, child: widget.child);
}

class _SlideGradientTransform extends GradientTransform {
  final double slide;
  const _SlideGradientTransform(this.slide);

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * slide, 0, 0);
}

/// Animated skeleton placeholder box. Shares the nearest [Shimmer] clock if present.
class ShimmerBox extends StatelessWidget {
  final double? width;
  final double? height;
  final BorderRadius? radius;
  final BoxShape shape;

  const ShimmerBox({
    super.key,
    this.width,
    this.height,
    this.radius,
    this.shape = BoxShape.rectangle,
  });

  // Two neutral greys on the pure-white page: enough contrast to read as a
  // placeholder, not enough to look like content.
  static const _base = LegacyColors.shimmerBase;
  static const _highlight = LegacyColors.shimmerHighlight;

  @override
  Widget build(BuildContext context) {
    final anim = Shimmer.maybeOf(context);
    if (anim == null) {
      return Shimmer(
        child: _ShimmerFill(
          width: width,
          height: height,
          radius: radius,
          shape: shape,
        ),
      );
    }
    return _ShimmerFill(
      width: width,
      height: height,
      radius: radius,
      shape: shape,
      anim: anim,
    );
  }
}

class _ShimmerFill extends StatelessWidget {
  final double? width;
  final double? height;
  final BorderRadius? radius;
  final BoxShape shape;
  final Animation<double>? anim;

  const _ShimmerFill({
    required this.width,
    required this.height,
    required this.radius,
    required this.shape,
    this.anim,
  });

  @override
  Widget build(BuildContext context) {
    final clock = anim ?? Shimmer.maybeOf(context)!;
    final br = shape == BoxShape.circle
        ? null
        : (radius ?? BorderRadius.circular(12));
    return AnimatedBuilder(
      animation: clock,
      builder: (_, _) {
        final slide = clock.value * 2 - 1;
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            shape: shape,
            borderRadius: br,
            gradient: LinearGradient(
              begin: const Alignment(-1.0, -0.2),
              end: const Alignment(1.0, 0.2),
              colors: const [
                ShimmerBox._base,
                ShimmerBox._highlight,
                ShimmerBox._base,
              ],
              stops: const [0.15, 0.5, 0.85],
              transform: _SlideGradientTransform(slide),
            ),
          ),
        );
      },
    );
  }
}

/// Single-line text skeleton.
class ShimmerLine extends StatelessWidget {
  final double width;
  final double height;
  const ShimmerLine({
    super.key,
    this.width = double.infinity,
    this.height = 13,
  });

  @override
  Widget build(BuildContext context) => ShimmerBox(
    width: width,
    height: height,
    radius: BorderRadius.circular(height / 2),
  );
}

/// Skeleton list of cards (orders, sell requests, repairs, notifications, jobs, models).
class ShimmerList extends StatelessWidget {
  final int count;
  final double itemHeight;
  final EdgeInsets padding;
  final bool showAvatar;
  final bool shrinkWrap;

  const ShimmerList({
    super.key,
    this.count = 6,
    this.itemHeight = 76,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.page,
      16,
      AppSpacing.page,
      24,
    ),
    this.showAvatar = true,
    this.shrinkWrap = false,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: ListView.separated(
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
        padding: padding,
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, _) => Container(
          height: itemHeight,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: LegacyColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: IconColors.border),
          ),
          child: Row(
            children: [
              if (showAvatar) ...[
                const ShimmerBox(
                  width: 48,
                  height: 48,
                  radius: BorderRadius.all(Radius.circular(12)),
                ),
                const SizedBox(width: 12),
              ],
              const Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerLine(width: 160, height: 14),
                    SizedBox(height: 8),
                    ShimmerLine(width: 110, height: 11),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const ShimmerBox(
                width: 56,
                height: 22,
                radius: BorderRadius.all(Radius.circular(999)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 2-column skeleton grid of product / listing cards.
class ShimmerProductGrid extends StatelessWidget {
  final int count;
  final double cardHeight;
  final EdgeInsets padding;
  final bool shrinkWrap;

  const ShimmerProductGrid({
    super.key,
    this.count = 4,
    this.cardHeight = 286,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.page),
    this.shrinkWrap = true,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: GridView.builder(
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
        padding: padding,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: cardHeight,
        ),
        itemCount: count,
        itemBuilder: (_, _) => Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: LegacyColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: IconColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ShimmerBox(
                  width: double.infinity,
                  radius: BorderRadius.all(Radius.circular(12)),
                ),
              ),
              SizedBox(height: 10),
              ShimmerLine(width: 130, height: 13),
              SizedBox(height: 5),
              ShimmerLine(width: 90, height: 10),
              Spacer(),
              Row(
                children: [
                  Expanded(child: ShimmerLine(width: 70, height: 17)),
                  SizedBox(width: 8),
                  ShimmerBox(
                    width: 36,
                    height: 36,
                    radius: BorderRadius.all(Radius.circular(10)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-page shimmer for the store home (banner, trust strip, categories,
/// brands, deals).
class ShimmerShopHome extends StatelessWidget {
  const ShimmerShopHome({super.key});

  @override
  Widget build(BuildContext context) {
    // Matches the banner's own 2:1 ratio, so the page does not resize when the
    // real artwork replaces the skeleton.
    final bannerHeight =
        ((MediaQuery.sizeOf(context).width - AppSpacing.page * 2) / 2).clamp(
          140.0,
          240.0,
        );
    return Shimmer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 28),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: ShimmerBox(
              height: bannerHeight,
              radius: const BorderRadius.all(Radius.circular(14)),
            ),
          ),
          const SizedBox(height: 24),
          // Trust strip.
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: ShimmerBox(
              height: 58,
              radius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: ShimmerLine(width: 150, height: 18),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 94,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              itemCount: 5,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, _) => const SizedBox(
                width: 68,
                child: Column(
                  children: [
                    ShimmerBox(
                      width: 64,
                      height: 64,
                      radius: BorderRadius.all(Radius.circular(16)),
                    ),
                    SizedBox(height: 8),
                    ShimmerLine(width: 48, height: 9),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: ShimmerLine(width: 120, height: 18),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              itemCount: 5,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, _) => const ShimmerBox(
                width: 78,
                height: 38,
                radius: BorderRadius.all(Radius.circular(999)),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: ShimmerLine(width: 160, height: 18),
          ),
          const SizedBox(height: 12),
          const ShimmerProductGrid(count: 4, cardHeight: 286),
        ],
      ),
    );
  }
}

/// Shimmer for Marketplace browse (brand chips + 2-col listing grid).
class ShimmerMarketGrid extends StatelessWidget {
  const ShimmerMarketGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 50,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              itemCount: 5,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, _) => const ShimmerBox(
                width: 68,
                height: 36,
                radius: BorderRadius.all(Radius.circular(999)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const ShimmerProductGrid(
            count: 4,
            cardHeight: 272,
            padding: EdgeInsets.symmetric(horizontal: 20),
          ),
        ],
      ),
    );
  }
}

/// Shimmer for DevicePickerScreen brand selection grid.
class ShimmerBrandGrid extends StatelessWidget {
  const ShimmerBrandGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
        children: [
          const ShimmerLine(width: 130, height: 15),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 76,
            ),
            itemCount: 9,
            itemBuilder: (_, _) => Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: LegacyColors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: IconColors.border),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ShimmerBox(width: 28, height: 28, shape: BoxShape.circle),
                  SizedBox(height: 8),
                  ShimmerLine(width: 52, height: 11),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shimmer for detail pages (product, listing, sell/repair/order detail, staff job detail).
///
/// The placeholder cards repeat until the screen is covered. Three of them was
/// a little over half a tall phone, so the page loaded as a shimmer that
/// stopped two thirds of the way down with a band of dead white beneath it —
/// which reads as a page that has finished loading badly rather than one still
/// loading. Every caller puts this inside a scroll view, so running a little
/// past the fold costs nothing: it scrolls, exactly as the real page does.
class ShimmerDetail extends StatelessWidget {
  final bool showHero;
  const ShimmerDetail({super.key, this.showHero = true});

  /// One placeholder card: 16dp padding twice, three lines, the gaps between
  /// them, its border, and the gap to the next card.
  static const _cardExtent = 32.0 + 57.0 + 2.0 + 12.0;

  /// Everything above the cards: the padding, the hero, and the two lines.
  double _headerExtent() => 20.0 + 28.0 + (showHero ? 260.0 : 0.0) + 68.0;

  /// How many cards it takes to reach the bottom of the screen.
  ///
  /// Measured against the window rather than the layout: every caller hands
  /// this an unbounded height (a scroll view), so there is no constraint to
  /// read. The window is therefore an over-estimate — it ignores the app bar
  /// above — and that is the right direction to be wrong in, since one card
  /// too many scrolls and one too few leaves the gap this is here to close.
  /// The ceiling is only a guard against a pathological window height; it is
  /// well clear of a tablet in portrait, which is the tallest the app runs in.
  int _cardCount(BuildContext context) {
    final room = MediaQuery.sizeOf(context).height - _headerExtent();
    return (room / _cardExtent).ceil().clamp(3, 16);
  }

  @override
  Widget build(BuildContext context) {
    final cards = _cardCount(context);
    return Shimmer(
      child: ListView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          if (showHero) ...[
            const ShimmerBox(
              height: 240,
              radius: BorderRadius.all(Radius.circular(20)),
            ),
            const SizedBox(height: 20),
          ],
          const ShimmerLine(width: 220, height: 22),
          const SizedBox(height: 10),
          const ShimmerLine(width: 130, height: 16),
          const SizedBox(height: 20),
          for (var i = 0; i < cards; i++) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: LegacyColors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: IconColors.border),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerLine(width: 140, height: 15),
                  SizedBox(height: 10),
                  ShimmerLine(height: 12),
                  SizedBox(height: 8),
                  ShimmerLine(width: 190, height: 12),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

/// Compact shimmer for inline store picker options.
class ShimmerStoreOptions extends StatelessWidget {
  const ShimmerStoreOptions({super.key});

  @override
  Widget build(BuildContext context) {
    return const Shimmer(
      child: Column(
        children: [
          ShimmerBox(height: 68, radius: BorderRadius.all(Radius.circular(16))),
          SizedBox(height: 8),
          ShimmerBox(height: 68, radius: BorderRadius.all(Radius.circular(16))),
        ],
      ),
    );
  }
}
