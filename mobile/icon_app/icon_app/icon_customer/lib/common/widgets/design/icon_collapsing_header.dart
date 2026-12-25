import 'package:flutter/material.dart';

import 'package:flutter/rendering.dart';

import '../../../theme/theme.dart';
import 'icon_navigation.dart';

/// A pinned header whose top block collapses while the search bar stays.
///
/// Why this and not a `SliverAppBar`: a `SliverAppBar` collapses by clipping
/// its toolbar, so halfway through a scroll the service switcher is a row of
/// half tabs with their labels cut off. Here the top block instead *leaves* —
/// it slides up behind the search bar and is fully transparent well before it
/// would be half visible — so the header is only ever shown whole or not at
/// all.
///
/// The search bar is laid out from the bottom of the header, which is the one
/// thing that never moves, and the status-bar inset is part of the header's
/// own extent, so nothing can end up under the clock.
class IconCollapsingHeader extends SliverPersistentHeaderDelegate {
  /// The app header — the iCON lockup and the circle actions — which sits at
  /// the top of the collapsing block.
  final Widget header;

  /// The row that collapses with it: the service switcher, when the screen is
  /// inside the shell, *below* the header. The lockup is what names the
  /// screen, so it leads; the switcher sits with the search bar it filters.
  final Widget? switcher;

  /// The row that stays pinned above the search bar (e.g. Brand New / Renewed).
  final Widget? pinnedSwitcher;

  /// The row that stays pinned.
  final Widget searchBar;

  /// The window's top inset, which the header reserves itself.
  final double topInset;

  /// The text scale the header's rows are laid out at.
  ///
  /// The three row heights are constants, so without this the header reserved
  /// 48dp for a search bar that wanted 72 and the sliver clipped the
  /// difference. The owning screen reads it from the same [MediaQuery] the
  /// rows will, and a change to it rebuilds the delegate.
  final double textScale;

  /// Whether a border is drawn along the bottom edge. Off at the very top of
  /// the page, so the header reads as part of the page until it starts to
  /// overlap content.
  final bool showBorder;

  final Color background;
  final Color borderColor;

  /// How far the header's bottom corners are rounded.
  ///
  /// Zero when the header is the same white as the page, which is how a
  /// hairline-separated palette wants it. A coloured masthead instead reads as
  /// a block laid over the page, and that only works if it has a bottom edge
  /// of its own.
  final double bottomRadius;

  /// Draws the collapsing block through [InverseColors], so a masthead on a
  /// dark ground re-roles its own chrome.
  final bool inverseChrome;

  const IconCollapsingHeader({
    required this.header,
    required this.searchBar,
    required this.topInset,
    required this.background,
    required this.borderColor,
    this.textScale = 1.0,
    this.switcher,
    this.pinnedSwitcher,
    this.showBorder = true,
    this.bottomRadius = 0,
    this.inverseChrome = false,
  });

  /// How much taller the header's rows are than their design size.
  ///
  /// Capped with the search bar's own cap, so the two cannot disagree about
  /// how tall the pinned row is.
  double get _scale => textScale.clamp(1.0, 1.6);

  static const _gap = 10.0;

  /// Breathing room between the status bar and the first row.
  static const _topPad = 4.0;

  /// Top pad + header + gap + switcher + gap, when there is a switcher.
  double get _collapsibleHeight =>
      _topPad +
      IconAppHeader.height * _scale +
      (switcher == null ? 0 : _gap + IconServiceSwitcher.height * _scale) +
      _gap;

  double get _pinnedSwitcherHeight =>
      pinnedSwitcher == null ? 0 : IconServiceSwitcher.height * _scale;

  /// Search bar (plus optional pinned switcher) and the gap below it.
  double get _pinnedHeight =>
      (pinnedSwitcher == null ? 0 : _pinnedSwitcherHeight + _gap) +
      IconSearchBar.height * _scale +
      _gap;

  /// The pinned row's height, which the search bar is laid out at.
  double get _searchHeight => IconSearchBar.height * _scale;

  @override
  double get maxExtent => topInset + _collapsibleHeight + _pinnedHeight;

  @override
  double get minExtent => topInset + _pinnedHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final collapsible = _collapsibleHeight;
    // 0 fully open, 1 fully collapsed.
    final t = collapsible == 0
        ? 1.0
        : (shrinkOffset / collapsible).clamp(0.0, 1.0);

    // The block leaves by sliding up at *half* the scroll's speed while it
    // fades, and both numbers are derived rather than felt.
    //
    // Why half: the sliver loses `shrinkOffset` of height from the bottom, so
    // a block anchored at `topInset` would be cropped — bottom gap first, then
    // the switcher, then the header — long before a fade could hide it.
    // Rising at half speed, the block's bottom edge climbs faster than the
    // sliver's does: a crop needs `0.5 * s` to pass `_pinnedHeight`, and the
    // fade is already done at `s = 0.5 * _collapsibleHeight`, well short of
    // the `2 * _pinnedHeight` a crop would take, at every text scale.
    //
    // Why 0.5 for the fade: at full transparency the block has risen by
    // `0.25 * _collapsibleHeight` — about 30 dp — so its top passes under the
    // status bar only once there is nothing left to see, on a device with no
    // notch as much as on one with a tall inset.
    //
    // Re-derive both if you change the block's order or its heights.
    final lift = shrinkOffset.clamp(0.0, collapsible) * 0.5;
    final opacity = (1 - t / 0.5).clamp(0.0, 1.0);

    final radius = BorderRadius.vertical(
      bottom: Radius.circular(bottomRadius),
    );

    return Material(
      color: background,
      clipBehavior: bottomRadius > 0 ? Clip.antiAlias : Clip.none,
      borderRadius: bottomRadius > 0 ? radius : null,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: bottomRadius > 0 ? radius : null,
          border: Border(
            bottom: BorderSide(
              color: showBorder && t > 0.02 ? borderColor : Colors.transparent,
              width: AppSize.hairline,
            ),
          ),
        ),
        child: Stack(
          children: [
            // The collapsing block, drawn first so the pinned search bar sits
            // over it as the header closes on it.
            if (opacity > 0)
              Positioned(
                top: topInset - lift,
                left: AppSpacing.page,
                right: AppSpacing.page,
                height: collapsible,
                child: Opacity(
                  opacity: opacity,
                  child: _chrome(
                    Column(
                      children: [
                        const SizedBox(height: _topPad),
                        header,
                        if (switcher != null) ...[
                          const SizedBox(height: _gap),
                          switcher!,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            if (pinnedSwitcher != null)
              Positioned(
                left: AppSpacing.page,
                right: AppSpacing.page,
                bottom: _gap + _searchHeight + _gap,
                height: _pinnedSwitcherHeight,
                child: _chrome(pinnedSwitcher!),
              ),
            // The search bar, anchored to the bottom edge: the one row that
            // keeps its position for the whole scroll.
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
    );
  }

  Widget _chrome(Widget child) =>
      inverseChrome ? InverseColors(child: child) : child;

  @override
  OverScrollHeaderStretchConfiguration? get stretchConfiguration => null;

  @override
  bool shouldRebuild(IconCollapsingHeader old) =>
      old.textScale != textScale ||
      old.switcher != switcher ||
      old.pinnedSwitcher != pinnedSwitcher ||
      old.header != header ||
      old.searchBar != searchBar ||
      old.topInset != topInset ||
      old.showBorder != showBorder ||
      old.background != background ||
      old.borderColor != borderColor ||
      old.bottomRadius != bottomRadius ||
      old.inverseChrome != inverseChrome;
}
