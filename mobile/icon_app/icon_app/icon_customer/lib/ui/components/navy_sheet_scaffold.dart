import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/theme.dart';

/// Draws the bar over a [NavySheetScaffold]. [solid] turns true once the page
/// has scrolled far enough for the white sheet to reach the bar.
typedef NavyBarBuilder = Widget Function(BuildContext context, bool solid);

/// ─────────────────────────────────────────────────────────────────────────────
/// A navy block at the top of the page with a rounded white sheet drawn up over
/// the foot of it. The product page and the exchange flow are both this.
///
/// The navy scrolls away with the page and the sheet follows it up. [topBar],
/// when there is one, stays: clear while it is over the navy, solid navy once
/// the sheet arrives underneath, so its white icons always have something dark
/// behind them.
///
/// [header] and [topBar] are drawn in [InverseColors], so they ask for
/// `textPrimary` and get white. [slivers] are on the sheet, in the page's
/// ordinary colours.
/// ─────────────────────────────────────────────────────────────────────────────
class NavySheetScaffold extends StatefulWidget {
  /// What is on the navy. It is given the space below the status bar and
  /// [topBar], and as much height as it wants.
  final Widget header;

  /// Drawn behind [header] and right up under the status bar: the soft light on
  /// the product stage.
  final Widget? backdrop;

  final List<Widget> slivers;
  final NavyBarBuilder? topBar;
  final Widget? bottomBar;
  final ScrollController? controller;
  final RefreshCallback? onRefresh;

  const NavySheetScaffold({
    super.key,
    required this.header,
    required this.slivers,
    this.backdrop,
    this.topBar,
    this.bottomBar,
    this.controller,
    this.onRefresh,
  });

  /// The height [topBar] is given, below the status bar.
  static double barHeightOf(BuildContext context) =>
      AppMasthead.barHeight * AppMasthead.scaleOf(context);

  @override
  State<NavySheetScaffold> createState() => _NavySheetScaffoldState();
}

class _NavySheetScaffoldState extends State<NavySheetScaffold> {
  final _headerKey = GlobalKey();
  final _solid = ValueNotifier(false);

  @override
  void dispose() {
    _solid.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    // Only the page itself: a rail inside the sheet scrolls too.
    if (n.depth != 0 || widget.topBar == null) return false;
    final navy = _headerKey.currentContext?.size?.height;
    if (navy == null) return false;
    final bar =
        MediaQuery.paddingOf(context).top +
        NavySheetScaffold.barHeightOf(context);
    _solid.value = n.metrics.pixels >= navy - AppMasthead.sheetOverlap - bar;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Widget page = CustomScrollView(
      controller: widget.controller,
      physics: widget.onRefresh == null
          ? null
          : const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(child: _navy(context)),
        DecoratedSliver(
          decoration: BoxDecoration(color: colors.surface),
          sliver: SliverMainAxisGroup(slivers: widget.slivers),
        ),
        // A short page: the sheet still reaches the bottom of the screen.
        SliverFillRemaining(
          hasScrollBody: false,
          child: ColoredBox(color: colors.surface),
        ),
      ],
    );
    if (widget.onRefresh != null) {
      page = RefreshIndicator(onRefresh: widget.onRefresh!, child: page);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: AppPalette.transparent,
        systemNavigationBarColor: colors.surface,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: colors.surface,
        bottomNavigationBar: widget.bottomBar,
        body: Stack(
          children: [
            // Seen only when the page is pulled past its end, where it carries
            // on the colour of whichever end that is.
            Positioned.fill(
              child: Column(
                children: [
                  Expanded(child: ColoredBox(color: colors.surfaceInverse)),
                  Expanded(child: ColoredBox(color: colors.surface)),
                ],
              ),
            ),
            NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: page,
            ),
            if (widget.topBar != null) _bar(context),
          ],
        ),
      ),
    );
  }

  Widget _navy(BuildContext context) {
    final colors = context.colors;
    final top =
        MediaQuery.paddingOf(context).top +
        (widget.topBar == null ? 0 : NavySheetScaffold.barHeightOf(context));

    return DecoratedBox(
      key: _headerKey,
      decoration: BoxDecoration(gradient: AppMasthead.ground(colors)),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (widget.backdrop != null) Positioned.fill(child: widget.backdrop!),
          Padding(
            padding: EdgeInsets.only(
              top: top,
              bottom: AppMasthead.sheetOverlap,
            ),
            child: SizedBox(
              width: double.infinity,
              child: InverseColors(
                ground: colors.surfaceInverse,
                child: widget.header,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            // One pixel into the sheet below. The header can end on a fraction
            // of a pixel, and two soft edges meeting there let a line of navy
            // through.
            bottom: -AppSize.hairline,
            height: AppMasthead.sheetOverlap + AppSize.hairline,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppMasthead.sheetR,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar(BuildContext context) {
    final colors = context.colors;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ValueListenableBuilder<bool>(
        valueListenable: _solid,
        builder: (context, solid, _) => AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.standard),
          curve: AppMotion.curve,
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          color: solid
              ? colors.surfaceInverse
              : colors.surfaceInverse.withValues(alpha: 0),
          child: SizedBox(
            height: NavySheetScaffold.barHeightOf(context),
            child: InverseColors(
              ground: colors.surfaceInverse,
              child: Builder(
                builder: (context) => widget.topBar!(context, solid),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
