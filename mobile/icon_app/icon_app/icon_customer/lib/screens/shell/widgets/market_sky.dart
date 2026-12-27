import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_collapsing_header.dart';
import '../../../common/widgets/design/icon_navigation.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import 'service_bar.dart';

/// The Store / Marketplace / Repair tabs as the Marketplace and the Repair page
/// wear them: which one is open, and who is told when another is tapped. Null on
/// a page that has no tabs above it.
typedef MarketTabs = ({int open, ValueChanged<int> onSelect});

/// ─────────────────────────────────────────────────────────────────────────────
/// What is behind the Marketplace and the Repair page: the sky of the shop's
/// header, and the white of the open tab laid over it.
///
/// It is one layer under the whole list and not a part of the first row, because
/// it is higher than that row: on the Marketplace the sky ends under the first
/// phones. It follows the list as it is scrolled.
///
/// With a dark header, and with none, there is sky behind the tabs only and the
/// page is plain white, so that the dark words on it can always be read.
/// ─────────────────────────────────────────────────────────────────────────────
class MarketSky extends StatelessWidget {
  final HeaderLook? look;
  final MarketTabs? tabs;

  /// The list this moves with. Null stands still.
  final ScrollController? scroll;

  /// The open tab is the top of a white panel, for the map, and not a pane that
  /// is lost in the page.
  final bool panel;

  const MarketSky({
    super.key,
    required this.look,
    required this.tabs,
    this.scroll,
    this.panel = false,
  });

  static bool isLight(HeaderLook? look) => look != null && look.light;

  /// What the page is made of under the sky.
  static Color ground(BuildContext context, HeaderLook? look) =>
      isLight(look) ? context.market.ground : context.colors.pageGround;

  /// Where the open tab ends and the page begins.
  static double tabsFoot(BuildContext context) =>
      IconCollapsingHeader.tabsTopFor(MediaQuery.paddingOf(context).top) +
      FolderTabs.tabHeightOf(context);

  @override
  Widget build(BuildContext context) {
    final tabs = this.tabs;
    if (tabs == null) return const SizedBox.shrink();

    final topInset = MediaQuery.paddingOf(context).top;
    final scale = chromeScale(context);
    final foot = tabsFoot(context);
    final top = IconCollapsingHeader.tabsTopFor(topInset);
    final behind = AppMasthead.behindTabs(context.colors);
    final glass = isLight(look) && !panel;
    final sky = foot + AppMarket.sky * scale;
    final height = glass ? foot + AppMarket.glass * scale : foot;

    final layer = HeaderColors(
      look: look,
      ground: behind,
      child: SizedBox(
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Shown only where a list can be pulled past its top.
            Positioned(
              left: 0,
              right: 0,
              top: -height,
              height: height + 1,
              child: ColoredBox(color: look?.top ?? behind),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: glass ? sky : foot,
              child: HeaderSky(
                look: look,
                ground: behind,
                topInset: topInset,
                fade: glass ? (height: sky, into: ground(context, look)) : null,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: top,
              bottom: 0,
              child: FolderShape(
                selectedIndex: tabs.open,
                count: IconService.values.length,
                page: glass ? null : context.colors.pageGround,
              ),
            ),
          ],
        ),
      ),
    );

    return _WithList(scroll: scroll, child: layer);
  }
}

/// The sky at the top of a page that has no tabs, Account: it goes over into the
/// page and is scrolled with it. With a dark header, and with none, a dark ground
/// that ends at [darkFoot].
class PageSky extends StatelessWidget {
  final HeaderLook? look;
  final ScrollController scroll;
  final double darkFoot;

  const PageSky({
    super.key,
    required this.look,
    required this.scroll,
    required this.darkFoot,
  });

  @override
  Widget build(BuildContext context) {
    final light = MarketSky.isLight(look);
    final behind = AppMasthead.behindTabs(context.colors);
    final height = light
        ? MarketSky.tabsFoot(context) + AppMarket.sky * chromeScale(context)
        : darkFoot;
    return _WithList(
      scroll: scroll,
      child: SizedBox(
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Shown only where a list can be pulled past its top.
            Positioned(
              left: 0,
              right: 0,
              top: -height,
              height: height + 1,
              child: ColoredBox(color: look?.top ?? behind),
            ),
            // Under the foot of the sky, where large words make the top higher
            // than a header is.
            if (!light)
              Positioned.fill(child: ColoredBox(color: look?.bottom ?? behind)),
            Positioned.fill(
              child: HeaderSky(
                look: look,
                ground: behind,
                topInset: MediaQuery.paddingOf(context).top,
                fade: light
                    ? (height: height, into: context.market.ground)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// [child] at the top of the page, moving with the list of [scroll]. Null stands
/// still.
class _WithList extends StatelessWidget {
  final ScrollController? scroll;
  final Widget child;

  const _WithList({required this.scroll, required this.child});

  @override
  Widget build(BuildContext context) {
    final scroll = this.scroll;
    if (scroll == null) {
      return Align(alignment: Alignment.topCenter, child: child);
    }
    return IgnorePointer(
      child: ClipRect(
        child: AnimatedBuilder(
          animation: scroll,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, scroll.hasClients ? -scroll.offset : 0),
            child: child,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: RepaintBoundary(child: child),
          ),
        ),
      ),
    );
  }
}

/// The tabs themselves, over [MarketSky], with [child] under them.
class MarketTabRow extends StatelessWidget {
  final HeaderLook? look;
  final MarketTabs? tabs;
  final Widget child;

  const MarketTabRow({
    super.key,
    required this.look,
    required this.tabs,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final tabs = this.tabs;
    if (tabs == null) {
      return Padding(
        padding: EdgeInsets.only(top: topInset + AppSpacing.s8),
        child: child,
      );
    }
    return Padding(
      padding: EdgeInsets.only(top: IconCollapsingHeader.tabsTopFor(topInset)),
      child: HeaderColors(
        look: look,
        ground: AppMasthead.behindTabs(context.colors),
        child: IconServiceTabs(
          activeIndex: tabs.open,
          onSelect: tabs.onSelect,
          bare: true,
          // The open tab is a piece of the page under it, whatever is behind it.
          page: context.colors.pageGround,
          // The page under the tabs has the page's own colours again.
          child: Theme(data: Theme.of(context), child: child),
        ),
      ),
    );
  }
}
