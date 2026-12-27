import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/theme.dart';
import 'sheet_top.dart';

/// Draws the bar over a [SheetScaffold]. [solid] turns true once the page
/// has scrolled far enough for the white sheet to reach the bar.
typedef SheetBarBuilder = Widget Function(BuildContext context, bool solid);

/// ─────────────────────────────────────────────────────────────────────────────
/// A sky blue stage at the top of the page with a rounded white sheet drawn up
/// over the foot of it: the product page.
///
/// The stage scrolls away with the page and the sheet follows it up. [topBar],
/// when there is one, stays: clear while it is over the stage, solid white once
/// the sheet arrives underneath.
///
/// [header] and [topBar] are drawn in [LightBlockColors]. [slivers] are on the
/// sheet, in the page's ordinary colours.
/// ─────────────────────────────────────────────────────────────────────────────
class SheetScaffold extends StatefulWidget {
  /// What is on the stage. It is given the space below the status bar and
  /// [topBar], and as much height as it wants.
  final Widget header;

  /// Drawn behind [header] and right up under the status bar: the light behind
  /// the phone.
  final Widget? backdrop;

  final List<Widget> slivers;
  final SheetBarBuilder? topBar;
  final Widget? bottomBar;
  final ScrollController? controller;
  final RefreshCallback? onRefresh;

  /// The stage, when it is not the product page's sky.
  final LinearGradient? stageGround;

  /// Laid over the stage behind [topBar] and the clock, for a stage that may be
  /// dark: a photograph. It goes when the bar turns solid.
  final LinearGradient? barVeil;

  /// The solid bar has a soft shadow instead of a line.
  final bool raisedBar;

  /// How much of the stage the sheet covers.
  final double overlap;

  const SheetScaffold({
    super.key,
    required this.header,
    required this.slivers,
    this.backdrop,
    this.topBar,
    this.bottomBar,
    this.controller,
    this.onRefresh,
    this.stageGround,
    this.barVeil,
    this.raisedBar = false,
    this.overlap = AppMasthead.sheetOverlap,
  });

  /// The height [topBar] is given, below the status bar.
  static double barHeightOf(BuildContext context) =>
      AppMasthead.barHeight * AppMasthead.scaleOf(context);

  @override
  State<SheetScaffold> createState() => _SheetScaffoldState();
}

class _SheetScaffoldState extends State<SheetScaffold> {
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
    final stage = _headerKey.currentContext?.size?.height;
    if (stage == null) return false;
    final bar =
        MediaQuery.paddingOf(context).top + SheetScaffold.barHeightOf(context);
    _solid.value = n.metrics.pixels >= stage - widget.overlap - bar;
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
        SliverToBoxAdapter(child: _stage(context)),
        DecoratedSliver(
          decoration: BoxDecoration(color: colors.pageGround),
          sliver: SliverMainAxisGroup(slivers: widget.slivers),
        ),
        // A short page: the sheet still reaches the bottom of the screen.
        SliverFillRemaining(
          hasScrollBody: false,
          child: ColoredBox(color: colors.pageGround),
        ),
      ],
    );
    if (widget.onRefresh != null) {
      page = RefreshIndicator(onRefresh: widget.onRefresh!, child: page);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: AppPalette.transparent,
        systemNavigationBarColor: colors.surface,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: colors.pageGround,
        bottomNavigationBar: widget.bottomBar,
        body: Stack(
          children: [
            // Seen only when the page is pulled past its end, where it carries
            // on the colour of whichever end that is.
            Positioned.fill(
              child: Column(
                children: [
                  Expanded(
                    child: ColoredBox(
                      color:
                          widget.stageGround?.colors.first ??
                          AppProduct.skyTop(colors),
                    ),
                  ),
                  Expanded(child: ColoredBox(color: colors.pageGround)),
                ],
              ),
            ),
            NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: page,
            ),
            if (widget.barVeil case final veil?) _veil(context, veil),
            if (widget.topBar != null) _bar(context),
          ],
        ),
      ),
    );
  }

  Widget _stage(BuildContext context) {
    final top =
        MediaQuery.paddingOf(context).top +
        (widget.topBar == null ? 0 : SheetScaffold.barHeightOf(context));

    return DecoratedBox(
      key: _headerKey,
      decoration: BoxDecoration(
        gradient: widget.stageGround ?? AppProduct.sky(context.colors),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (widget.backdrop case final light?) Positioned.fill(child: light),
          Padding(
            padding: EdgeInsets.only(top: top, bottom: widget.overlap),
            child: SizedBox(
              width: double.infinity,
              child: LightBlockColors(child: widget.header),
            ),
          ),
          SheetTop(overlap: widget.overlap),
        ],
      ),
    );
  }

  Widget _veil(BuildContext context, LinearGradient veil) => Positioned(
    top: 0,
    left: 0,
    right: 0,
    height:
        MediaQuery.paddingOf(context).top + SheetScaffold.barHeightOf(context),
    child: IgnorePointer(
      child: ValueListenableBuilder<bool>(
        valueListenable: _solid,
        builder: (context, solid, child) => AnimatedOpacity(
          opacity: solid ? 0 : 1,
          duration: AppMotion.of(context, AppListing.bar),
          child: child,
        ),
        child: DecoratedBox(decoration: BoxDecoration(gradient: veil)),
      ),
    ),
  );

  Widget _bar(BuildContext context) {
    final colors = context.colors;
    final raised = widget.raisedBar;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ValueListenableBuilder<bool>(
        valueListenable: _solid,
        builder: (context, solid, _) => AnimatedContainer(
          duration: AppMotion.of(
            context,
            raised ? AppListing.bar : AppMotion.standard,
          ),
          curve: AppMotion.curve,
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          decoration: BoxDecoration(
            color: colors.pageGround.withValues(alpha: solid ? 1 : 0),
            boxShadow: raised && solid ? AppListing.barShadow(colors) : null,
            border: raised
                ? null
                : Border(
                    bottom: BorderSide(
                      color: colors.border.withValues(
                        alpha: solid ? colors.border.a : 0,
                      ),
                      width: AppSize.hairline,
                    ),
                  ),
          ),
          child: SizedBox(
            height: SheetScaffold.barHeightOf(context),
            child: LightBlockColors(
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
