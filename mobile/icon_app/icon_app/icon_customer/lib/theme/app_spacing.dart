import 'package:flutter/widgets.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The 4 dp spacing scale. Every gap, pad and inset in the app is one of these.
///
/// Named by size rather than by role, because a gap is the same gap wherever it
/// is; the few measurements that *are* roles ([page], [section]) get a name of
/// their own so they can be changed once.
/// ─────────────────────────────────────────────────────────────────────────────
class AppSpacing {
  const AppSpacing._();

  static const s4 = 4.0;
  static const s8 = 8.0;
  static const s12 = 12.0;
  static const s16 = 16.0;
  static const s20 = 20.0;
  static const s24 = 24.0;
  static const s32 = 32.0;
  static const s40 = 40.0;
  static const s48 = 48.0;

  /// The horizontal gutter of every screen. The service switcher, the logo row
  /// and the search field all share it, so their edges line up down the page.
  static const page = s20;

  /// The vertical gap between two top-level home sections.
  static const section = s32;

  /// The gap between a section heading and its content.
  static const heading = s12;

  /// The gap between two cards in the product grid.
  static const grid = s12;

  static const pageH = EdgeInsets.symmetric(horizontal: page);

  /// The padding of a scrolling screen body: the gutter either side, a small
  /// lead-in under the header, and enough tail for the last card to clear a
  /// sticky bottom bar.
  static const listPad = EdgeInsets.fromLTRB(page, s12, page, s24);
}

/// Component heights and icon sizes, so controls line up across screens.
class AppSize {
  const AppSize._();

  /// Search field, segmented switcher, tab bar.
  static const control = 48.0;

  /// Primary button.
  static const button = 54.0;

  /// Compact button or chip.
  static const chip = 40.0;

  /// A circular header icon button: back, share, wishlist, cart, bell.
  static const iconCircle = 44.0;

  /// The smallest a tappable area may be, whatever it looks like.
  ///
  /// 48 dp is Android's floor and clears iOS's 44 pt, so one number serves
  /// both. This is the *hit* area, not the paint: a 36 px pill is fine as long
  /// as what accepts the tap is this big. Material's own buttons already pad
  /// themselves — this constant is for the places that use a bare [InkWell] or
  /// [GestureDetector] and so get no padding.
  static const minTap = 48.0;

  /// A text link's minimum height. Lower than [minTap] because a link sits in
  /// running text, where a 48 dp row would break the paragraph.
  static const minTapText = 44.0;

  /// Hairline width. One logical pixel, the app's only separator.
  static const hairline = 1.0;

  static const iconSm = 16.0;
  static const icon = 20.0;
  static const iconLg = 24.0;

  /// An icon beside a word inside a folder tab.
  static const iconTab = 18.0;

  /// The line weight the supplied line icons are drawn at, on their 24 grid.
  /// The same 1.6 the bell, bag and microphone animations are drawn with, so
  /// an icon does not change weight in the moment it starts to move.
  static const glyphStroke = 1.6;

  /// A colour swatch on a product card, and the larger one on a product page.
  static const swatchSm = 20.0;
  static const swatch = 40.0;

  /// A product thumbnail in a list row — a best-seller rank, a model in the
  /// exchange flow. Big enough to tell two phones apart, small enough that the
  /// row stays one line of type tall.
  static const thumb = 52.0;

  /// The width the one action in a sticky bottom bar is held to, next to the
  /// price it acts on. Fixed rather than shrink-wrapped so "Add to cart" and
  /// "Go to bag (2)" occupy the same space and the bar does not twitch when
  /// the cart changes.
  static const actionWide = 168.0;

  /// The height of the iCON wordmark in the app header. Set from the mark's
  /// own proportions: tall enough to read beside the bronze service word,
  /// short enough that the header stays one 48 dp row.
  static const logo = 22.0;

  /// The same mark on the home masthead.
  static const logoMasthead = 25.0;
}
