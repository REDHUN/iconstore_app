import 'package:flutter/material.dart';

import '../../../common/widgets/shimmer.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';
import '../models/home_layout_model.dart';
import 'banner_carousel_section.dart';

/// One hero card, read from a banner.
class HeroSlide {
  final String title;
  final String? subtitle;

  /// The button's words. Null when the server sent none, and when it sent words
  /// with nowhere to go: a button that does nothing is worse than no button.
  final String? button;

  final String? imageUrl;

  /// The picture is a phone on a plain ground and has to be seen whole. The
  /// others are scenes that fill the card.
  final bool whole;

  /// The card behind the picture.
  final Color ground;

  final NavActionModel action;

  const HeroSlide({
    required this.title,
    required this.ground,
    this.subtitle,
    this.button,
    this.imageUrl,
    this.whole = false,
    this.action = const NavActionModel(),
  });

  factory HeroSlide.fromBanner(Map<String, dynamic> b, AppColors colors) {
    String? words(Object? v) {
      final s = '${v ?? ''}'.trim();
      return s.isEmpty ? null : s;
    }

    final action = bannerAction(b);
    final whole = b['image_fit'] == 'contain';
    return HeroSlide(
      title: words(b['headline'] ?? b['title']) ?? '',
      subtitle: words(b['subtitle']),
      button: action.type == 'none' ? null : words(b['cta_label']),
      imageUrl: words(b['image'] ?? b['image_url']),
      whole: whole,
      ground: AppPalette.fromHex(
        b['bg_color'],
        whole ? colors.surface : colors.surfaceInverse,
      ),
      action: action,
    );
  }

  /// The slides of [section], or none when the home page should not open with a
  /// hero: an older server, or a layout that did not ask for one.
  static List<HeroSlide> of(HomeSectionModel section, AppColors colors) {
    if (section.type != 'banner_carousel' ||
        section.config.displayStyle != 'hero_card') {
      return const [];
    }
    return [for (final b in section.items) HeroSlide.fromBanner(b, colors)];
  }

  bool get opens => action.type != 'none';

  /// What makes one card look different from another.
  String get key => '$imageUrl|$whole|${ground.toARGB32()}';

  /// The picture, decoded at the card's own width. The card and the colour
  /// behind the header both ask through here, so it is fetched once.
  ImageProvider? provider(BuildContext context) {
    final url = imageUrl;
    if (url == null) return null;
    final width =
        AppMasthead.heroCard.width * MediaQuery.devicePixelRatioOf(context);
    return ResizeImage.resizeIfNeeded(width.round(), null, NetworkImage(url));
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// The hero: tall cards on the navy masthead, with the words for the one in the
/// middle underneath, and the top of the white page drawn over its foot.
///
/// It goes round for ever in both directions, so there is always a card either
/// side. It moves itself every few seconds under the rules of [AutoAdvance];
/// there is no pause button because a finger on it is one.
/// ─────────────────────────────────────────────────────────────────────────────
class HeroCarousel extends StatefulWidget {
  final List<HeroSlide> slides;
  final Duration hold;
  final ValueChanged<NavActionModel> onAction;

  /// Told which slide is in the middle, for [HeroBackdrop].
  final ValueNotifier<int> current;

  const HeroCarousel({
    super.key,
    required this.slides,
    required this.hold,
    required this.onAction,
    required this.current,
  });

  /// How many lines to keep for [texts], which take turns in one place.
  ///
  /// One, as drawn, until the type is large: one line at 1.6 on a small phone
  /// keeps about half of a headline, so there it may take two. Asked of all the
  /// slides together, so that the longest of them sets the height and the page
  /// does not move when the cards do.
  static int _lines(
    BuildContext context,
    TextStyle style,
    Iterable<String> texts,
  ) {
    final scale = AppMasthead.scaleOf(context);
    if (scale <= 1.3) return 1;
    final room = MediaQuery.sizeOf(context).width - AppSpacing.page * 2;
    final long = texts.any(
      (t) => labelWidth(context, t, style, TextScaler.linear(scale)) > room,
    );
    return long ? 2 : 1;
  }

  static int _titleLines(BuildContext context, List<HeroSlide> slides) =>
      _lines(context, context.text.title, slides.map((s) => s.title));

  static int _subtitleLines(BuildContext context, List<HeroSlide> slides) =>
      _lines(
        context,
        context.text.bodySmall,
        slides.map((s) => s.subtitle ?? ''),
      );

  static double _textHeight(BuildContext context, TextStyle style, int lines) =>
      style.fontSize! * style.height! * AppMasthead.scaleOf(context) * lines;

  /// Where the title starts, from the top of the hero.
  static const titleTop =
      AppMasthead.heroGap + AppMasthead.heroCardHeight + AppSpacing.s16;

  static double _buttonHeight(BuildContext context) =>
      AppMasthead.heroButton * AppMasthead.scaleOf(context);

  /// The hero's full height at the text size in [context]. The same for all of
  /// [slides], so a card with no button does not make the page jump.
  static double heightOf(BuildContext context, List<HeroSlide> slides) =>
      titleTop +
      _textHeight(context, context.text.title, _titleLines(context, slides)) +
      AppSpacing.s4 +
      _textHeight(
        context,
        context.text.bodySmall,
        _subtitleLines(context, slides),
      ) +
      AppSpacing.s12 +
      _buttonHeight(context) +
      AppSpacing.s16 +
      AppMasthead.sheetOverlap;

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel>
    with SingleTickerProviderStateMixin, AutoAdvance {
  /// Far enough in that nobody swipes back to the beginning.
  static const _laps = 1000;

  PageController? _pages;

  @override
  int get slideCount => widget.slides.length;

  @override
  Duration get slideHold => widget.hold;

  int get _count => widget.slides.length;
  int get _index => widget.current.value % _count;

  PageController _controllerFor(double width) {
    final fraction = (AppMasthead.heroStep / width).clamp(0.1, 1.0);
    final existing = _pages;
    if (existing?.viewportFraction == fraction) return existing!;
    // Not disposed on the spot: this runs during layout, and the page view
    // still holds it until the new one has been handed over.
    if (existing != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => existing.dispose());
    }
    return _pages = PageController(
      viewportFraction: fraction,
      initialPage: _count > 1 ? _count * _laps + _index : 0,
    );
  }

  @override
  void advance() => _pages?.nextPage(
    duration: AppMotion.of(context, AppMotion.sheetIn),
    curve: AppMotion.curve,
  );

  void _onPage(int page) {
    setState(() => widget.current.value = page % _count);
    restartClock();
  }

  @override
  void dispose() {
    _pages?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      height: HeroCarousel.heightOf(context, widget.slides),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: InverseColors(
              ground: colors.surfaceInverse,
              child: Builder(builder: _content),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            // One pixel into the page below, so the two white edges cannot let
            // a line of navy through between them.
            bottom: -AppSize.hairline,
            height: AppMasthead.sheetOverlap + AppSize.hairline,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.pageGround,
                borderRadius: AppMasthead.sheetR,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    final slide = widget.slides[_index];
    final text = context.text;
    final titleLines = HeroCarousel._titleLines(context, widget.slides);
    final subtitleLines = HeroCarousel._subtitleLines(context, widget.slides);

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppMasthead.maxTextScale,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppMasthead.heroGap),
          SizedBox(
            height: AppMasthead.heroCardHeight,
            child: LayoutBuilder(
              builder: (context, box) => holdWhileTouched(
                PageView.builder(
                  controller: _controllerFor(box.maxWidth),
                  onPageChanged: _onPage,
                  clipBehavior: Clip.none,
                  physics: _count > 1
                      ? const BouncingScrollPhysics()
                      : const NeverScrollableScrollPhysics(),
                  itemCount: _count > 1 ? null : 1,
                  itemBuilder: (context, page) => _place(page),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          Padding(
            padding: AppSpacing.pageH,
            // The card already says these words to a screen reader.
            child: ExcludeSemantics(
              child: AnimatedSwitcher(
                duration: AppMotion.of(context, AppMotion.standard),
                child: Column(
                  key: ValueKey(_index),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: HeroCarousel._textHeight(
                        context,
                        text.title,
                        titleLines,
                      ),
                      child: Text(
                        slide.title,
                        maxLines: titleLines,
                        overflow: TextOverflow.ellipsis,
                        style: text.title,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    SizedBox(
                      height: HeroCarousel._textHeight(
                        context,
                        text.bodySmall,
                        subtitleLines,
                      ),
                      child: Text(
                        slide.subtitle ?? '',
                        maxLines: subtitleLines,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          SizedBox(
            height: HeroCarousel._buttonHeight(context),
            child: Padding(
              padding: AppSpacing.pageH,
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: slide.button == null
                          ? null
                          : _HeroButton(
                              label: slide.button!,
                              onTap: () => widget.onAction(slide.action),
                            ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s16),
                  if (_count > 1)
                    _Dashes(
                      count: _count,
                      index: _index,
                      progress: slideProgress,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A card at its place in the row: full size in the middle, smaller and
  /// fainter the further it is from there.
  ///
  /// Fainter by a wash of the masthead's navy over the card, not by [Opacity].
  /// On navy the two look the same, but a see-through card has to be drawn on a
  /// layer of its own in every frame of a scroll: measured on an Android
  /// emulator, that alone made half of the frames late instead of a third.
  Widget _place(int page) {
    final navy = context.colors.inverseGroundEnd;
    final slide = widget.slides[page % _count];
    final card = RepaintBoundary(
      child: _HeroCard(
        slide: slide,
        position: '${page % _count + 1} of $_count',
        onTap: slide.opens ? () => widget.onAction(slide.action) : null,
      ),
    );
    final pages = _pages!;
    return AnimatedBuilder(
      animation: pages,
      child: card,
      builder: (context, child) {
        final now = pages.hasClients && pages.position.haveDimensions
            ? pages.page!
            : pages.initialPage.toDouble();
        final away = (now - page).abs().clamp(0.0, 1.0);
        double between(double far) => 1 - (1 - far) * away;
        final faint = 1 - between(AppMasthead.heroNeighbourStrength);
        return Center(
          child: Transform.scale(
            scale: between(AppMasthead.heroNeighbourScale),
            child: OverflowBox(
              maxWidth: AppMasthead.heroCard.width,
              minWidth: AppMasthead.heroCard.width,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  color: navy.withValues(alpha: faint),
                  borderRadius: AppRadius.heroCardR,
                ),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HeroCard extends StatelessWidget {
  final HeroSlide slide;
  final String position;
  final VoidCallback? onTap;

  const _HeroCard({
    required this.slide,
    required this.position,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final picture = slide.provider(context);
    return AppPressable(
      onTap: onTap,
      scale: 0.985,
      semanticLabel: [
        slide.title,
        slide.subtitle ?? '',
        position,
      ].where((s) => s.isNotEmpty).join('. '),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: slide.ground,
          borderRadius: AppRadius.heroCardR,
          boxShadow: AppMasthead.lift,
        ),
        child: ClipRRect(
          borderRadius: AppRadius.heroCardR,
          child: picture == null
              ? const _NoPicture()
              // No padding: a picture sent to be shown whole brings its own
              // white round the phone.
              : Image(
                  image: picture,
                  fit: slide.whole ? BoxFit.contain : BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                  frameBuilder: (_, child, frame, ready) =>
                      ready || frame != null
                      ? child
                      : const ShimmerBox(
                          width: double.infinity,
                          height: double.infinity,
                        ),
                  errorBuilder: (_, _, _) => const _NoPicture(),
                ),
        ),
      ),
    );
  }
}

/// A picture that is missing or did not arrive: the shop's own mark on navy.
class _NoPicture extends StatelessWidget {
  const _NoPicture();

  @override
  Widget build(BuildContext context) => ColoredBox(
    // Inside [InverseColors], where the surface is the navy.
    color: context.colors.surface,
    child: Center(
      child: Image.asset(
        'assets/branding/icon_logo.png',
        height: AppSize.logo,
        excludeFromSemantics: true,
        color: context.colors.textPrimary,
      ),
    ),
  );
}

class _HeroButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _HeroButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppPressable(
      onTap: onTap,
      semanticLabel: label,
      enforceMinTap: false,
      child: Container(
        height: HeroCarousel._buttonHeight(context),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
        decoration: BoxDecoration(
          color: colors.actionPrimary,
          borderRadius: AppRadius.chipR,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.label.copyWith(
                  color: colors.onActionPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            AppIcon(
              AppGlyph.arrowRight,
              size: AppSize.iconTab,
              color: colors.onActionPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Which card is showing and how long it has left. Not a control: at this size
/// nobody could hit one, and the cards themselves can be swiped.
class _Dashes extends StatelessWidget {
  final int count;
  final int index;
  final Animation<double>? progress;

  const _Dashes({
    required this.count,
    required this.index,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final ink = context.colors.textPrimary;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.s4),
              AnimatedContainer(
                duration: AppMotion.of(context, AppMotion.standard),
                curve: AppMotion.curve,
                width: i == index ? AppMasthead.dashOpen : AppMasthead.dash,
                height: AppMasthead.dashHeight,
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: AppMasthead.dashRest(ink),
                  borderRadius: AppRadius.chipR,
                ),
                child: i != index
                    ? null
                    : AnimatedBuilder(
                        animation: progress ?? kAlwaysCompleteAnimation,
                        builder: (_, _) => FractionallySizedBox(
                          widthFactor: (progress?.value ?? 1).clamp(0.0, 1.0),
                          heightFactor: 1,
                          alignment: Alignment.centerLeft,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: ink,
                              borderRadius: AppRadius.chipR,
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
