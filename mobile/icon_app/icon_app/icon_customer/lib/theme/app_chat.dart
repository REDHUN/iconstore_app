import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_listing.dart';
import 'app_login.dart';
import 'app_market.dart';
import 'app_masthead.dart';
import 'app_radius.dart';
import 'app_repair.dart';
import 'app_seller.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The chat between a buyer and a seller: its measurements, and what it does not
/// share with the Seller hub and the Repair pages, whose top, sheet and cards it
/// wears.
///
/// Drawn for a screen 412 wide.
/// ─────────────────────────────────────────────────────────────────────────────
class AppChat {
  const AppChat._();

  // ── Colour ─────────────────────────────────────────────────────────────────
  /// The pale blue of the safety note, the quick replies and the button that
  /// cannot send yet.
  static Color pale(AppColors c) => MarketColors.of(c).mapCardView;

  // ── The top ────────────────────────────────────────────────────────────────
  static const avatar = 44.0;
  static const avatarIcon = AppSize.icon;
  static const personGap = AppSpacing.s12;
  static TextStyle letter(AppTextStyles t, Color on) =>
      AppSeller.letter(t, on).copyWith(fontSize: 18);
  static TextStyle person(AppTextStyles t, Color on) =>
      t.sectionSmall.copyWith(height: 25 / 20, color: on);
  static TextStyle role(AppTextStyles t, Color on) =>
      AppRepair.stepWords(t, on);

  /// How much smaller a long name or title gets before words of it are left out.
  static const nameLeast = 0.75;
  static const titleLeast = 0.88;

  /// The top as high as [SkySheetPage] makes it, without the clock and without
  /// the ad.
  static double top(double row) =>
      AppRepair.topPad -
      (AppSize.minTap - AppRepair.back) / 2 +
      (row > AppSize.minTap ? row : AppSize.minTap) +
      AppRepair.topFoot;

  /// The text on the sky does not get larger than this.
  static TextScaler onSky(TextScaler scaler) =>
      scaler.clamp(maxScaleFactor: AppMasthead.maxTextScale);

  // ── The ad ─────────────────────────────────────────────────────────────────
  static const adTop = 14.0;
  static const adR = AppMarket.cardR;
  static const adPad = 10.0;
  static const adPhoto = Size(62, 72);
  static const adPhotoR = BorderRadius.all(Radius.circular(15));
  static const adGap = AppSpacing.s12;
  static const adEnd = 2.0;
  static const adTitleLines = 2;
  static const adBadgeGap = AppSpacing.s8;

  /// With less room for the price and the title the button goes under them.
  static const adWordsLeast = 90.0;
  static const adButtonGap = 6.0;
  static const adButton = 44.0;
  static const adButtonR = BorderRadius.all(Radius.circular(adButton / 2));
  static const adButtonPad = EdgeInsets.symmetric(horizontal: 14, vertical: 8);

  /// While a message is being sent.
  static const wait = AppSeller.actionRest;
  static TextStyle price(AppTextStyles t) => AppSeller.price(t);
  static TextStyle title(AppTextStyles t) => AppMarket.spec(t);
  static TextStyle offer(AppTextStyles t, Color on) =>
      AppRepair.changeWords(t, on);

  // ── The safety note ────────────────────────────────────────────────────────
  static const noteTop = AppSpacing.s16;
  static const notePad = EdgeInsets.symmetric(horizontal: 14, vertical: 12);
  static const noteR = AppRadius.cardR;
  static const noteIcon = AppSize.icon;
  static const noteGap = AppSpacing.s12;
  static TextStyle note(AppTextStyles t) => AppMarket.distance(t);
  static TextStyle noteStrong(AppTextStyles t) =>
      note(t).copyWith(fontWeight: FontWeight.w600, color: AppMarket.ink(t));

  // ── The messages ───────────────────────────────────────────────────────────
  static const listTop = AppSpacing.s20;
  static const listFoot = AppSpacing.s8;
  static const gap = AppSpacing.s12;
  static const bubble = 288.0;

  /// On a narrow phone it still leaves a little free at the other side.
  static const bubbleShare = 0.9;
  static const bubblePad = EdgeInsets.symmetric(horizontal: 16, vertical: 11);
  static const _round = Radius.circular(20);
  static const _corner = Radius.circular(6);
  static BorderRadius bubbleR({required bool mine}) => BorderRadius.only(
    topLeft: _round,
    topRight: _round,
    bottomLeft: mine ? _round : _corner,
    bottomRight: mine ? _corner : _round,
  );
  static const timeTop = AppSpacing.s4;
  static const timeSide = 6.0;
  static TextStyle words(AppTextStyles t, Color on) =>
      t.body.copyWith(height: 21 / 15, color: on);
  static TextStyle time(AppTextStyles t) => AppMarket.foot(t);

  static const emptyCircle = 56.0;
  static const emptyIcon = AppSize.iconLg;
  static const emptyGap = 14.0;
  static const emptyWords = 280.0;
  static const emptyPad = AppSpacing.s16;
  static TextStyle empty(AppTextStyles t) => AppMarket.hint(t);

  // ── The foot ───────────────────────────────────────────────────────────────
  static const quick = AppSize.chip;
  static const quickR = AppRadius.panelR;

  /// Over and under large words.
  static const quickPad = 6.0;
  static const quickGap = AppSpacing.s8;

  /// Beside the words, at the least where they share the row, and where the row
  /// scrolls.
  static const quickSide = 10.0;
  static const quickSideWide = AppSpacing.s16;
  static const quickFoot = AppSpacing.s8;
  static TextStyle quickWords(AppTextStyles t) =>
      AppRepair.changeWords(t, AppMarket.ink(t));

  static const box = 56.0;
  static const boxR = BorderRadius.all(Radius.circular(box / 2));
  static const boxLeft = AppSpacing.s20;
  static const boxUp = AppSpacing.s4;
  static const boxFoot = AppSpacing.s12;
  static const boxLines = 4;

  /// Over and under the words, which are 22 high.
  static const boxPad = (box - 22) / 2;
  static const send = AppSize.iconCircle;
  static const sendIcon = AppSize.icon;

  /// Round the button, of which its touch area takes 2.
  static const sendOut = (box - AppSize.minTap) / 2;
  static const sendWait = 20.0;
  static const sendWaitLine = 2.0;

  /// What the button takes from the words, and what the cursor does.
  static const sendRoom = AppSize.minTap + sendOut;
  static const cursor = 3.0;
  static TextStyle typed(AppTextStyles t) =>
      t.body.copyWith(fontSize: 16, height: 22 / 16, color: AppMarket.ink(t));
  static TextStyle hint(AppTextStyles t) =>
      typed(t).copyWith(color: AppMarket.hint(t).color);

  static const closedPad = EdgeInsets.fromLTRB(20, 14, 20, 20);
  static TextStyle closed(AppTextStyles t) => AppMarket.hint(t);

  // ── What there is room for ─────────────────────────────────────────────────
  /// This much stays free for the messages.
  static const messagesLeast = 120.0;

  // ── Make an offer ──────────────────────────────────────────────────────────
  static const offerPad = EdgeInsets.fromLTRB(20, 12, 20, 16);
  static const close = AppSize.iconCircle;
  static const closeIcon = AppSize.icon;

  /// The round button reaches a little into the margin.
  static const closeOut = AppSpacing.s8;
  static const offerAdTop = AppSpacing.s8;
  static const offerPhoto = Size(52, 60);
  static const offerPhotoR = BorderRadius.all(Radius.circular(14));
  static const offerLabelTop = AppSpacing.s20;
  static const offerFieldTop = AppSpacing.s8;
  static const offerField = 64.0;
  static const offerFieldR = AppRadius.cardR;
  static const offerFieldPad = EdgeInsets.symmetric(horizontal: 18);
  static const offerLine = AppLogin.line;
  static const offerSignGap = 6.0;
  static const offerButtonTop = 18.0;
  static const offerButton = AppListing.button;
  static const offerButtonR = AppListing.buttonR;

  /// Of the amount. More would not be a price.
  static const offerDigits = 9;
  static TextStyle offerPrice(AppTextStyles t) =>
      price(t).copyWith(fontSize: 17, height: 22 / 17);
  static TextStyle offerTitle(AppTextStyles t) => AppMarket.hint(t);
  static TextStyle offerLabel(AppTextStyles t) => AppRepair.cardName(t);
  static TextStyle amount(AppTextStyles t) =>
      price(t).copyWith(fontSize: 26, height: 34 / 26);
}
