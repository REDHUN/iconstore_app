import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import 'icon_navigation.dart';

/// The Store's masthead: folder tabs, the logo row, the condition tabs and the
/// search field.
///
/// Scrolling, the folder tabs and the logo leave while the condition tabs and
/// the search stay pinned on solid navy.
///
/// Why this and not a `SliverAppBar`: a `SliverAppBar` collapses by clipping
/// its toolbar, so halfway through a scroll the tabs are a row of half tabs
/// with their labels cut off. Here the top block instead *leaves* — it slides
/// up behind the pinned rows and is fully transparent well before it would be
/// half visible — so the header is only ever shown whole or not at all.
///
/// The pinned rows are laid out from the bottom of the header, which is the one
/// thing that never moves, and the status-bar inset is part of the header's own
/// extent, so nothing can end up under the clock.
class IconCollapsingHeader extends SliverPersistentHeaderDelegate {
  /// Store, Marketplace and Repair. Null when the screen is on its own, with no
  /// shell above it to change service.
  final int? service;
  final ValueChanged<int>? onService;

  /// The logo and the bell and bag.
  final Widget header;

  /// Brand New / iCON Renewed.
  final Widget conditionTabs;

  final Widget searchBar;

  /// The window's top inset, which the header reserves itself.
  final double topInset;

  /// The text scale the header's rows are laid out at.
  ///
  /// The row heights are constants, so without this the header reserved 48dp
  /// for a search bar that wanted 72 and the sliver clipped the difference. The
  /// owning screen reads it from the same [MediaQuery] the rows will, and a
  /// change to it rebuilds the delegate.
  final double textScale;

  final Color ground;

  /// How far the page has scrolled, when there is a hero picture behind the
  /// header for it to be drawn over. Null draws the header on solid [ground].
  final ValueListenable<double>? overHero;

  const IconCollapsingHeader({
    required this.header,
    required this.conditionTabs,
    required this.searchBar,
    required this.topInset,
    required this.ground,
    this.service,
    this.onService,
    this.textScale = 1.0,
    this.overHero,
  });

  /// Capped where the rows themselves stop growing, so the two cannot disagree
  /// about how tall the header is.
  double get _scale => textScale.clamp(1.0, AppMasthead.maxTextScale);

  /// Breathing room between the status bar and the first row.
  static const _topPad = AppSpacing.s4;

  /// Above and below the search field.
  static const _gap = AppSpacing.s16;

  bool get _hasTabs => service != null && onService != null;

  double get _tabsHeight => _hasTabs ? AppMasthead.tabHeight * _scale : 0;
  double get _searchHeight => AppSize.control * _scale;

  /// What leaves: the folder tabs and the logo row.
  double get _collapsible =>
      _topPad + _tabsHeight + AppMasthead.logoRow * _scale;

  /// What stays: the condition tabs and the search field.
  double get _pinned =>
      AppMasthead.underlineTabHeight * _scale + _gap + _searchHeight + _gap;

  @override
  double get maxExtent => topInset + _collapsible + _pinned;

  @override
  double get minExtent => topInset + _pinned;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    // 0 fully open, 1 fully collapsed.
    final t = (shrinkOffset / _collapsible).clamp(0.0, 1.0);

    // The block leaves by sliding up at *half* the scroll's speed while it
    // fades, and both numbers are derived rather than felt.
    //
    // Why half: the sliver loses `shrinkOffset` of height from the bottom, so
    // the pinned rows climb over a block that stands still. Rising at half
    // speed, the logo row is `0.5 * shrinkOffset` under them, and by the time
    // that reaches the logo itself the fade has finished.
    //
    // Why 0.5 for the fade: at full transparency the block has risen by
    // `0.25 * _collapsible` — under 30 dp — so its top passes under the status
    // bar only once there is nothing left to see, on a device with no notch as
    // much as on one with a tall inset.
    //
    // Re-derive both if you change the block's order or its heights.
    final lift = shrinkOffset.clamp(0.0, _collapsible) * 0.5;
    final opacity = (1 - t / 0.5).clamp(0.0, 1.0);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: _ground(context, t, shrinkOffset)),
        Positioned.fill(
          child: InverseColors(
            ground: overHero == null ? null : ground,
            child: Stack(
              children: [
                // Drawn first, so the pinned rows sit over it as the header
                // closes on it.
                if (opacity > 0)
                  Positioned(
                    top: topInset + _topPad - lift,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Opacity(opacity: opacity, child: _leaving()),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: _gap + _searchHeight + _gap,
                  child: conditionTabs,
                ),
                Positioned(
                  left: AppSpacing.page,
                  right: AppSpacing.page,
                  bottom: _gap,
                  height: _searchHeight,
                  child: searchBar,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _leaving() {
    final row = Align(alignment: Alignment.topCenter, child: header);
    if (!_hasTabs) return row;
    return IconServiceTabs(
      activeIndex: service!,
      onSelect: onService!,
      child: row,
    );
  }

  /// The navy behind the header.
  ///
  /// Over a hero it is clear at the top of the page, where the picture's own
  /// colour is behind it, and becomes solid as soon as the page starts to pass
  /// underneath. There are two ways that can happen: the header has closed up
  /// ([t]), or it was closed and has been pulled open again half-way down the
  /// page, when it is whole but has a page full of phones behind it.
  Widget _ground(BuildContext context, double t, double shrinkOffset) {
    final edge = ground == context.colors.surface
        ? Border(
            bottom: BorderSide(
              color: t > 0.02
                  ? context.colors.borderHairline
                  : AppPalette.transparent,
              width: AppSize.hairline,
            ),
          )
        : null;
    Widget block(double strength) => DecoratedBox(
      decoration: BoxDecoration(
        color: ground.withValues(alpha: strength),
        border: edge,
        borderRadius: edge != null
            ? null
            : const BorderRadius.vertical(
                bottom: Radius.circular(AppMasthead.sheetRadius),
              ),
      ),
    );
    final scrolled = overHero;
    if (scrolled == null) return block(1);
    return ValueListenableBuilder<double>(
      valueListenable: scrolled,
      builder: (context, offset, _) {
        final behind = (offset - shrinkOffset) / AppMasthead.heroGap;
        return block((behind > t ? behind : t).clamp(0.0, 1.0));
      },
    );
  }

  @override
  bool shouldRebuild(IconCollapsingHeader old) =>
      old.textScale != textScale ||
      old.service != service ||
      old.onService != onService ||
      old.header != header ||
      old.conditionTabs != conditionTabs ||
      old.searchBar != searchBar ||
      old.topInset != topInset ||
      old.ground != ground ||
      old.overHero != overHero;
}
