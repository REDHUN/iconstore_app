import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_collapsing_header.dart';
import '../../../common/widgets/design/icon_navigation.dart';
import '../../../state/market_state.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';
import '../../shell/widgets/service_bar.dart';

/// The Store / Marketplace / Repair tabs as the Marketplace page wears them:
/// which one is open, and who is told when another is tapped. Null on a page
/// that has no tabs above it.
typedef MarketTabs = ({int open, ValueChanged<int> onSelect});

/// ─────────────────────────────────────────────────────────────────────────────
/// What is behind the Marketplace page: the sky of the shop's header, and the
/// white of the open tab laid over it.
///
/// It is one layer under the whole list and not a part of the first row, because
/// it is higher than that row: the sky ends under the first phones. It follows
/// the list as it is scrolled.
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

    final scroll = this.scroll;
    if (scroll == null) {
      return Align(alignment: Alignment.topCenter, child: layer);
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
            child: RepaintBoundary(child: layer),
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

/// The top of the page over the map: the tabs on their sky, and under them a
/// white panel with [child] in it, which the open tab is part of.
class MarketMapPanel extends StatelessWidget {
  final HeaderLook? look;
  final MarketTabs? tabs;
  final Widget child;

  const MarketMapPanel({
    super.key,
    required this.look,
    required this.tabs,
    required this.child,
  });

  /// Where it ends, with a [child] as high as the search.
  static double footOf(BuildContext context, MarketTabs? tabs) =>
      (tabs == null
          ? MediaQuery.paddingOf(context).top + AppSpacing.s8
          : MarketSky.tabsFoot(context)) +
      AppMarket.mapPanelTop +
      AppSize.control * chromeScale(context) +
      AppMarket.mapPanelFoot;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: AppMarket.mapPanelR,
      boxShadow: context.market.cardShadow,
    ),
    child: SizedBox(
      height: footOf(context, tabs),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: MarketSky(look: look, tabs: tabs, panel: true),
            ),
          ),
          MarketTabRow(
            look: look,
            tabs: tabs,
            child: Padding(
              padding: const EdgeInsets.only(top: AppMarket.mapPanelTop),
              child: child,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Where the buyer is looking, the name of the page, and its three buttons.
class MarketTitle extends StatelessWidget {
  final MarketState market;
  final VoidCallback onPlace;
  final VoidCallback onAlerts;
  final VoidCallback onChats;

  /// Account in the classic layout, and Post an ad in the other.
  final ({AppGlyph glyph, String name, VoidCallback onTap}) last;

  const MarketTitle({
    super.key,
    required this.market,
    required this.onPlace,
    required this.onAlerts,
    required this.onChats,
    required this.last,
  });

  @override
  Widget build(BuildContext context) {
    final scale = chromeScale(context);
    const actions =
        AppMarket.actionStep * 2 + AppMarket.action - AppMarket.actionOut;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppMasthead.maxTextScale,
      child: Builder(
        builder: (context) {
          final text = context.text;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  top: AppMarket.titleTop * scale,
                  right: actions,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Marketplace',
                        maxLines: 1,
                        style: AppMarket.title(text),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: actions,
                top: AppMarket.placeTop,
                height: AppMarket.placeTap * scale,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _place(context),
                ),
              ),
              Positioned(
                right: -AppMarket.actionOut,
                top: AppMarket.actionsTop * scale,
                child: SizedBox(
                  width: actions + AppMarket.actionOut,
                  height: AppMarket.action,
                  child: Stack(
                    children: [
                      _action(
                        context,
                        0,
                        AppGlyph.bell,
                        'Saved alerts',
                        onAlerts,
                      ),
                      _action(
                        context,
                        1,
                        AppGlyph.chat,
                        'Chats',
                        onChats,
                        count: market.unread,
                      ),
                      _action(context, 2, last.glyph, last.name, last.onTap),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _action(
    BuildContext context,
    int index,
    AppGlyph glyph,
    String name,
    VoidCallback onTap, {
    int count = 0,
  }) => Positioned(
    left: AppMarket.actionStep * index,
    child: Tooltip(
      message: name,
      excludeFromSemantics: true,
      child: AppPressable(
        onTap: onTap,
        semanticLabel: count > 0 ? '$name, $count unread' : name,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AppIcon(glyph, color: context.market.mark),
            if (count > 0)
              Positioned(top: 4, right: 2, child: CountBadge(count: count)),
          ],
        ),
      ),
    ),
  );

  Widget _place(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final text = context.text;
      final style = AppMarket.place(text);
      final name = market.placeLabel;
      final far = market.hasPlace
          ? ' · ${MarketState.radiusText(market.radiusKm)}'
          : '';
      final scaler = MediaQuery.textScalerOf(context);
      const icons =
          AppMarket.placeIcon + AppMarket.placeArrow + AppSpacing.s4 * 2;
      final words = labelWidth(context, '$name$far', style, scaler);
      final fit = ((box.maxWidth - icons) / (words + 1)).clamp(
        AppMarket.shrink(style, scaler),
        1.0,
      );
      final size = style.fontSize!;
      return _placeRow(
        context,
        text,
        name,
        far,
        TextScaler.linear(scaler.scale(size) / size * fit),
      );
    },
  );

  Widget _placeRow(
    BuildContext context,
    AppTextStyles text,
    String name,
    String far,
    TextScaler scaler,
  ) {
    return AppPressable(
      onTap: onPlace,
      semanticLabel: market.hasPlace
          ? '${market.placeLabel}, ${MarketState.radiusText(market.radiusKm)}, change place'
          : '${market.placeLabel}, change place',
      enforceMinTap: false,
      child: SizedBox(
        height: double.infinity,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: AppMarket.placeIcon,
              child: market.locating
                  ? Padding(
                      padding: const EdgeInsets.all(
                        (AppMarket.placeIcon - AppMarket.placeBusy) / 2,
                      ),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.market.orange,
                      ),
                    )
                  : AppIcon(
                      AppGlyph.pin,
                      size: AppMarket.placeIcon,
                      color: context.market.orange,
                    ),
            ),
            const SizedBox(width: AppSpacing.s4),
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: scaler,
                style: AppMarket.place(text),
              ),
            ),
            if (far.isNotEmpty)
              Text(far, textScaler: scaler, style: AppMarket.distance(text)),
            const SizedBox(width: AppSpacing.s4),
            AppIcon(
              AppGlyph.chevronDown,
              size: AppMarket.placeArrow,
              color: context.market.quiet,
            ),
          ],
        ),
      ),
    );
  }
}
