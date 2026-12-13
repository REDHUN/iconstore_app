import 'package:flutter/material.dart';

import '../../../core/colors/app_colors.dart';
import 'package:flutter/rendering.dart';

import '../../../core/design.dart';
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
  /// The row that collapses: the service switcher, when the screen is inside
  /// the shell, above the app header.
  final Widget? switcher;
  final Widget header;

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

  const IconCollapsingHeader({
    required this.header,
    required this.searchBar,
    required this.topInset,
    required this.background,
    required this.borderColor,
    this.textScale = 1.0,
    this.switcher,
    this.showBorder = true,
  });

  /// How much taller the header's rows are than their design size.
  ///
  /// Capped with the search bar's own cap, so the two cannot disagree about
  /// how tall the pinned row is.
  double get _scale => textScale.clamp(1.0, 1.6);

  static const _gap = 10.0;

  /// Breathing room between the status bar and the first row.
  static const _topPad = 4.0;

  /// Top pad + switcher + gap + header + gap, when there is a switcher.
  double get _collapsibleHeight =>
      _topPad +
      (switcher == null ? 0 : IconServiceSwitcher.height * _scale + _gap) +
      IconAppHeader.height * _scale +
      _gap;

  /// Search bar + the gap below it.
  double get _pinnedHeight => IconSearchBar.height * _scale + _gap;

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

    // Gone by 35% of the collapse. That figure is derived, not felt.
    //
    // The block is pinned to the top of the header and is *not* translated
    // upwards, so the shrinking sliver can only ever crop it from the bottom.
    // Laid out switcher-first, the order the crop eats through is: the bottom
    // gap, the app header row, the middle gap, and the tabs last — which it
    // cannot reach before `shrinkOffset` passes most of the block. Finishing
    // the fade at 35% therefore puts the switcher at zero opacity well before
    // anything could cut it, on any status-bar inset including none.
    //
    // (An upward slide would look livelier and was the first attempt, but it
    // exposes the *top* of the block — the tabs — as soon as the slide exceeds
    // the status-bar inset, which on a device without a notch is immediately.)
    //
    // Re-derive this if you change the block's order or its heights.
    final opacity = (1 - t / 0.35).clamp(0.0, 1.0);

    return Material(
      color: background,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: showBorder && t > 0.02
                  ? borderColor
                  : AppColors.transparent,
              width: 1,
            ),
          ),
        ),
        child: Stack(
          children: [
            // The collapsing block, drawn first so the pinned search bar sits
            // over it as the header closes on it.
            if (opacity > 0)
              Positioned(
                top: topInset,
                left: IconSpace.screen,
                right: IconSpace.screen,
                height: collapsible,
                child: Opacity(
                  opacity: opacity,
                  child: Column(
                    children: [
                      const SizedBox(height: _topPad),
                      if (switcher != null) ...[
                        switcher!,
                        const SizedBox(height: _gap),
                      ],
                      header,
                    ],
                  ),
                ),
              ),
            // The search bar, anchored to the bottom edge: the one row that
            // keeps its position for the whole scroll.
            Positioned(
              left: IconSpace.screen,
              right: IconSpace.screen,
              bottom: _gap,
              height: _searchHeight,
              child: searchBar,
            ),
          ],
        ),
      ),
    );
  }

  @override
  OverScrollHeaderStretchConfiguration? get stretchConfiguration => null;

  @override
  bool shouldRebuild(IconCollapsingHeader old) =>
      old.textScale != textScale ||
      old.switcher != switcher ||
      old.header != header ||
      old.searchBar != searchBar ||
      old.topInset != topInset ||
      old.showBorder != showBorder ||
      old.background != background ||
      old.borderColor != borderColor;
}
