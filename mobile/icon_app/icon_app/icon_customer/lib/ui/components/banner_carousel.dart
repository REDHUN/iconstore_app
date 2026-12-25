import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_pressable.dart';
import 'app_surface.dart';

/// One campaign banner, as the home builder sends it.
class BannerSlide {
  final String? imageUrl;

  /// What a screen reader is told. A banner is a picture of an offer; without
  /// this it is an unlabelled image and the offer is invisible.
  final String semanticLabel;

  final VoidCallback? onTap;

  const BannerSlide({required this.semanticLabel, this.imageUrl, this.onTap});
}

/// ─────────────────────────────────────────────────────────────────────────────
/// The campaign banners at the top of the home page.
///
/// Image only — no text laid over it by the app. The artwork carries its own
/// words, set by whoever designed the campaign, and the whole banner is one tap
/// target because every part of an offer is the offer.
///
/// The active dot fills as a five-second progress bar rather than just sitting
/// lit, so a shopper can see the carousel is about to move and has a moment to
/// stop it. Under reduced motion it does not advance at all and the dots are
/// plain — an auto-advancing carousel is exactly what "remove animations" is
/// asking to be spared.
/// ─────────────────────────────────────────────────────────────────────────────
class BannerCarousel extends StatefulWidget {
  final List<BannerSlide> slides;

  /// How long each banner holds before the next.
  final Duration hold;

  final double aspectRatio;

  /// The page gutter the active banner lines up with, so its edges sit on the
  /// same line as the section headings above and the cards below.
  final double gutter;

  /// How much of the next banner shows past the gutter.
  ///
  /// The cue that there is more to see. Without it a carousel of three reads
  /// as one picture, and the dots are the only thing saying otherwise — which
  /// a shopper scrolling past does not stop to read.
  final double peek;

  const BannerCarousel({
    super.key,
    required this.slides,
    this.hold = AppMotion.bannerHold,
    this.aspectRatio = 2.1,
    this.gutter = AppSpacing.page,
    this.peek = AppSpacing.s12,
  });

  @override
  State<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<BannerCarousel>
    with SingleTickerProviderStateMixin {
  PageController? _page;
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: widget.hold,
  );

  int _index = 0;
  bool _running = false;

  /// True while the shopper has hold of the carousel.
  ///
  /// The clock stops then: a banner that slides away under the thumb is the
  /// carousel taking the page back off whoever is reading it.
  bool _held = false;

  /// The controller, built once the width is known: the viewport fraction is
  /// what lines the active banner up with the page gutter while letting the
  /// next one show past it.
  PageController _controllerFor(double width) {
    final fraction = _fractionFor(width);
    final existing = _page;
    if (existing != null && existing.viewportFraction == fraction) {
      return existing;
    }
    existing?.dispose();
    return _page = PageController(
      viewportFraction: fraction,
      initialPage: _index,
    );
  }

  /// How much of the viewport one page takes.
  ///
  /// A page holds the banner (the width inside the gutters) plus the gap to
  /// the next one. Centred by [PageView]'s own padding, that puts the banner's
  /// edges exactly on the gutter and leaves [BannerCarousel.peek] of the
  /// neighbour showing either side.
  double _fractionFor(double width) {
    if (width <= 0) return 1;
    final slide = width - widget.gutter * 2;
    final page = slide + _gap;
    return (page / width).clamp(0.1, 1.0);
  }

  /// The gap between two banners: the peek either side of the gutter, doubled
  /// so neither neighbour sits closer than the other.
  double get _gap => widget.peek * 2;

  @override
  void initState() {
    super.initState();
    _progress.addStatusListener(_onProgress);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decided here rather than in initState because it depends on MediaQuery,
    // and a shopper can turn "remove animations" on while the app is open.
    final shouldRun = !context.reducedMotion && widget.slides.length > 1;
    if (shouldRun == _running) return;
    _running = shouldRun;
    if (shouldRun) {
      _progress.forward(from: 0);
    } else {
      _progress.stop();
      _progress.value = 0;
    }
  }

  void _onProgress(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted || _held) return;
    _goTo((_index + 1) % widget.slides.length);
  }

  void _goTo(int index) {
    _page?.animateToPage(
      index,
      duration: AppMotion.standard,
      curve: AppMotion.curve,
    );
  }

  /// Stops the clock while a finger is down and restarts it on release, so the
  /// banner a shopper stopped on gets its full hold.
  bool _onScroll(ScrollNotification note) {
    if (note is ScrollStartNotification && note.dragDetails != null) {
      _held = true;
      if (_running) _progress.stop();
    } else if (note is ScrollEndNotification) {
      _held = false;
      if (_running) _progress.forward(from: 0);
    }
    return false;
  }

  /// A swipe restarts the clock: a shopper who just moved the carousel
  /// themselves should get the full five seconds on what they landed on.
  void _onPageChanged(int index) {
    setState(() => _index = index);
    if (_running) _progress.forward(from: 0);
  }

  @override
  void dispose() {
    _progress.removeStatusListener(_onProgress);
    _progress.dispose();
    _page?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.slides.isEmpty) return const SizedBox.shrink();

    final many = widget.slides.length > 1;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final controller = _controllerFor(constraints.maxWidth);
            // The banner has the ratio, not the row it sits in. Measured off
            // the full width, the row came out taller than its banners and
            // `cover` made up the difference by cutting the sides off the
            // artwork — more of them the wider the gutter.
            final banner = constraints.maxWidth - widget.gutter * 2;
            return SizedBox(
              height: banner / widget.aspectRatio,
              child: NotificationListener<ScrollNotification>(
                onNotification: _onScroll,
                child: PageView.builder(
                  controller: controller,
                  onPageChanged: _onPageChanged,
                  // One banner is not a carousel: letting it scroll gives a
                  // rubber-band on a page that cannot move.
                  physics: many
                      ? const BouncingScrollPhysics()
                      : const NeverScrollableScrollPhysics(),
                  itemCount: widget.slides.length,
                  itemBuilder: (context, i) {
                    final slide = widget.slides[i];
                    return Padding(
                      // Half the gap each side, so the two halves between two
                      // banners add up to one gap.
                      padding: EdgeInsets.symmetric(horizontal: _gap / 2),
                      child: AppPressable(
                        onTap: slide.onTap,
                        semanticLabel: slide.semanticLabel,
                        enforceMinTap: false,
                        scale: 0.985,
                        child: AppImagePanel(
                          url: slide.imageUrl,
                          aspectRatio: widget.aspectRatio,
                          fit: BoxFit.cover,
                          bordered: false,
                          emptyLabel: '',
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
        if (many)
          // No gap above: the dots pad themselves, which is what makes them
          // big enough to tap.
          _Dots(
            count: widget.slides.length,
            index: _index,
            progress: _running ? _progress : null,
            onSelect: _goTo,
          ),
      ],
    );
  }
}

/// The dots.
///
/// The active one is a bar that fills over the hold, so a shopper can see the
/// carousel is about to move and has a moment to stop it; the rest are muted
/// circles. Under reduced motion [progress] is null and the active bar is
/// simply full — the one thing "remove animations" must not keep doing is
/// animate.
///
/// Each is tappable, with a hit area far larger than the paint: a 6 dp dot is
/// a target nobody can hit, and a carousel whose dots do nothing is a control
/// that lies about being one.
class _Dots extends StatelessWidget {
  final int count;
  final int index;
  final Animation<double>? progress;
  final ValueChanged<int> onSelect;

  const _Dots({
    required this.count,
    required this.index,
    required this.onSelect,
    this.progress,
  });

  static const _dot = 6.0;
  static const _activeWidth = 22.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Widget bar(int i) {
      final active = i == index;
      final track = Container(
        height: _dot,
        width: active ? _activeWidth : _dot,
        decoration: BoxDecoration(
          color: colors.surfaceSelected,
          borderRadius: AppRadius.chipR,
        ),
        alignment: Alignment.centerLeft,
        child: !active
            ? null
            : progress == null
            ? Container(
                decoration: BoxDecoration(
                  color: colors.actionPrimary,
                  borderRadius: AppRadius.chipR,
                ),
              )
            : AnimatedBuilder(
                animation: progress!,
                builder: (context, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress!.value.clamp(0.08, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: colors.actionPrimary,
                      borderRadius: AppRadius.chipR,
                    ),
                  ),
                ),
              ),
      );

      return Semantics(
        button: true,
        selected: active,
        label: 'Banner ${i + 1} of $count',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: active ? null : () => onSelect(i),
          child: Padding(
            // The paint is 6 dp tall; this is what makes it tappable.
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s4 / 2,
              vertical: AppSpacing.s12,
            ),
            child: AnimatedSize(
              duration: AppMotion.of(context, AppMotion.standard),
              curve: AppMotion.curve,
              child: track,
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [for (var i = 0; i < count; i++) bar(i)],
    );
  }
}
