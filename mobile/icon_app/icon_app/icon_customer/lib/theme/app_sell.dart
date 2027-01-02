import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'app_account.dart';
import 'app_cart.dart';
import 'app_colors.dart';
import 'app_market.dart';
import 'app_radius.dart';
import 'app_repair.dart';
import 'app_seller.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The pages where a customer sells a phone, or exchanges it: their measurements,
/// and what they do not share with the Repair pages, whose top, cards and search
/// they have.
///
/// Drawn for a screen 412 wide.
/// ─────────────────────────────────────────────────────────────────────────────
class AppSell {
  const AppSell._();

  // ── Colour ─────────────────────────────────────────────────────────────────
  /// An answer that is not chosen, and the row of one that is.
  static Color pale(AppColors c) => MarketColors.of(c).mapCardView;

  /// The round ground behind a phone.
  static LinearGradient photoGround(AppColors c) => AppCart.photoGround(c);

  // ── What they share ────────────────────────────────────────────────────────
  static const steps = 4;
  static const cardR = AppMarket.cardR;
  static const gap = AppSpacing.s12;
  static const pageTop = AppSpacing.s20;
  static const pageFoot = AppMarket.pageFoot;
  static const sectionTop = 26.0;
  static const sectionGap = AppSpacing.s12;
  static TextStyle section(AppTextStyles t) => AppRepair.howTitle(t);
  static const sectionHintTop = 2.0;
  static TextStyle sectionHint(AppTextStyles t) => AppRepair.hint(t);
  static TextStyle sectionEnd(AppTextStyles t) => AppMarket.distance(t);

  /// The line round a chosen card. It stands outside, so that nothing in the card
  /// moves.
  static const chosenLine = 2.0;

  /// The words over which a page puts things under each other that stood side by
  /// side.
  static const roomyScale = AppRepair.roomyScale;

  static const radio = 24.0;
  static const radioLine = 1.5;
  static const radioDot = 10.0;
  static const radioGap = 14.0;
  static Color radioRest(AppColors c) => c.borderStrong;

  static const button = 56.0;
  static const buttonR = AppRepair.barButtonR;

  /// Between the step and the phone at the other end of its row.
  static const aboutGap = AppSpacing.s16;

  /// A screen on its side has room for the phone from this width up.
  static const aboutWide = 720.0;

  // ── The brand page: its top ────────────────────────────────────────────────
  static TextStyle title(AppTextStyles t, Color on) => t.title.copyWith(
    fontSize: 34,
    height: 39 / 34,
    letterSpacing: -0.9,
    color: on,
  );
  static const titleTop = 33.0;
  static const backTop = AppAccount.titleTopBack;
  static const backFoot = 2.0;
  static const stepTop = 13.0;
  static const barsWidth = 164.0;
  static const topFoot = 30.0;

  static const boy = AppAccount.boy;

  /// Where the boy and the light behind him are, from the right margin of the page
  /// and from the top of the search, which cuts him off. The phone in his hand
  /// ends inside the screen.
  static const boySize = Size(251.3, 290);
  static const boyRight = -49.0;
  static const boySeen = 179.5;
  static const light = 166.0;
  static const lightRight = 14.0;
  static const lightSeen = 163.0;

  /// How much of the width he and the light take, and the smallest he may get
  /// before he goes.
  static const boyRoom = 180.0;
  static const boyGap = AppSpacing.s4;
  static const boyLeast = 0.55;

  static double boyScale(double free) {
    final scale = (free - boyGap) / boyRoom;
    return scale < boyLeast ? 0 : math.min(1, scale);
  }

  /// How far a dark ground goes behind the search.
  static const darkUnder = search / 2;

  static const search = 58.0;

  // ── The brands ─────────────────────────────────────────────────────────────
  static const brandGap = 10.0;
  static const brand = 106.0;

  // ── How it works ───────────────────────────────────────────────────────────
  static const howPad = EdgeInsets.fromLTRB(8, 18, 8, 18);
  static const howSide = 6.0;
  static const howBox = 64.0;
  static const howNameTop = 6.0;
  static const howRowGap = AppSpacing.s16;
  static const howRowPad = EdgeInsets.all(AppSpacing.s16);
  static const howWordsGap = AppSpacing.s16;
  static TextStyle howName(AppTextStyles t) =>
      t.buttonSmall.copyWith(letterSpacing: 0, color: AppMarket.ink(t));
  static TextStyle howText(AppTextStyles t) => AppMarket.distance(t);

  /// The files have more or less clear room round what is on them: each is as
  /// high as makes that about 56.
  static const howPictures = [
    ('assets/illustrations/welcome/item_tag.webp', 72.0),
    ('assets/illustrations/welcome/item_parcel.webp', 58.0),
    ('assets/illustrations/props/item_coin.webp', 58.0),
  ];

  // ── The phones ─────────────────────────────────────────────────────────────
  static const phoneR = AppRadius.heroR;
  static const popular = 148.0;
  static const phoneTop = 18.0;
  static const phonePhoto = 118.0;
  static const phoneNameTop = AppSpacing.s12;
  static const phoneFoot = 18.0;
  static const phoneSide = 10.0;
  static const phoneLines = 3;
  static const phoneLeast = 0.8;
  static TextStyle phoneName(AppTextStyles t) => t.button.copyWith(
    height: 21 / 16,
    letterSpacing: 0,
    color: AppMarket.ink(t),
  );
  static TextStyle upTo(AppTextStyles t) => AppMarket.hint(t);
  static TextStyle upToPrice(AppTextStyles t, Color on) =>
      t.label.copyWith(height: 20 / 14, letterSpacing: 0, color: on);
  static const pillsTop = AppSpacing.s12;
  static const phonesTop = AppSpacing.s12;
  static const phonesTopAlone = AppSpacing.s16;

  /// Two side by side, more on a wide screen, and one for large words.
  static int phones(double width, double scale) =>
      switch ((width >= 700, scale > roomyScale)) {
        (true, true) => 2,
        (true, false) => 4,
        (false, true) => 1,
        (false, false) => 2,
      };

  // ── Choose variant ─────────────────────────────────────────────────────────
  static const phoneCard = 188.0;
  static const phoneCardPad = AppSpacing.s20;
  static const selling = 148.0;

  /// From the right edge of the card to the middle of the ground and the phone.
  static const sellingMiddle = 80.0;
  static const sellingGround = 182.0;

  /// The words stand over the foot of the ground, and not over the phone.
  static const sellingWordsEnd = 164.0;

  /// With less room than this beside the phone, and with large words, it is
  /// smaller and stands over them.
  static const sellingWordsLeast = 120.0;
  static const sellingSmall = 100.0;
  static const sellingNameTop = 2.0;
  static const sellingNameLines = 6;
  static const sellingNameLeast = 0.8;
  static TextStyle sellingWords(AppTextStyles t) => AppMarket.hint(t);
  static TextStyle sellingName(AppTextStyles t) => t.section.copyWith(
    fontSize: 25,
    height: 30 / 25,
    color: AppMarket.ink(t),
  );
  static TextStyle change(AppTextStyles t, Color on) =>
      AppRepair.changeWords(t, on);
  static const helpTop = 2.0;
  static const helpIcon = AppSize.iconSm;
  static const helpGap = 7.0;
  static TextStyle help(AppTextStyles t) => AppRepair.hint(t);

  static const variant = 80.0;
  static const variantPad = EdgeInsets.symmetric(horizontal: 18, vertical: 12);
  static const variantGap = AppSpacing.s12;
  static TextStyle variantName(AppTextStyles t) => t.button.copyWith(
    fontSize: 18,
    height: 24 / 18,
    letterSpacing: -0.1,
    color: AppMarket.ink(t),
  );
  static TextStyle variantSmall(AppTextStyles t) => AppMarket.distance(t);
  static TextStyle variantPrice(AppTextStyles t) =>
      AppRepair.price(t).copyWith(height: 23 / 18);

  // ── The questions ──────────────────────────────────────────────────────────
  static TextStyle intro(AppTextStyles t) => AppRepair.hint(t);
  static TextStyle count(AppTextStyles t) => t.label.copyWith(
    height: 20 / 14,
    letterSpacing: 0,
    color: AppMarket.ink(t),
  );
  static const introGap = 14.0;
  static const questionTop = AppSpacing.s16;
  static const questionLeft = 18.0;
  static const questionRight = AppSpacing.s16;
  static const questionHelpTop = 2.0;
  static TextStyle question(AppTextStyles t) => AppRepair.pricedName(t);
  static TextStyle questionHelp(AppTextStyles t) => AppMarket.distance(t);

  static const shortAnswer = Size(58, 48);
  static const shortAnswerR = AppRadius.buttonR;
  static const shortAnswerGap = AppSpacing.s8;
  static const shortAnswerSide = 6.0;
  static const shortAnswerStart = AppSpacing.s12;
  static TextStyle shortAnswerWords(AppTextStyles t, Color on) =>
      t.buttonSmall.copyWith(letterSpacing: 0, color: on);

  static const answersTop = 10.0;
  static const answersFoot = 10.0;
  static const answerSide = AppSpacing.s8;
  static const answer = 50.0;
  static const answerR = AppRadius.buttonR;
  static const answerPad = EdgeInsets.fromLTRB(10, 10, 10, 10);
  static const answerGap = AppSpacing.s12;
  static TextStyle answerWords(AppTextStyles t, {required bool chosen}) =>
      t.bodyStrong.copyWith(
        height: 20 / 15,
        fontWeight: chosen ? FontWeight.w600 : FontWeight.w400,
        color: AppMarket.ink(t),
      );

  static const tilesTop = AppSpacing.s12;
  static const tilesSide = AppSpacing.s12;
  static const tilesFoot = AppSpacing.s16;
  static const tile = 60.0;
  static const tileR = AppRadius.buttonR;
  static const tileGap = AppSpacing.s8;
  static const tilePad = EdgeInsets.symmetric(horizontal: 12, vertical: 10);
  static const tileTick = 18.0;
  static const tileTickGap = 6.0;
  static TextStyle tileWords(AppTextStyles t, Color on) => t.label.copyWith(
    height: 18 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    color: on,
  );

  // ── Your price ─────────────────────────────────────────────────────────────
  /// The ground of "Want cash today instead?", and the quiet words on it.
  static LinearGradient priceGround(AppColors c) => AppSeller.cashGround(c);
  static Color priceQuiet(AppColors c) => AppSeller.cashLine(c);
  static const priceR = AppRadius.heroCardR;
  static const pricePad = AppSpacing.s20;
  static const pricePhoto = 128.0;
  static const pricePhotoSmall = 84.0;

  /// The width of the photo is this part of its height.
  static const photoPart = 0.78;
  static const priceGap = AppSpacing.s12;
  static const priceNameTop = 14.0;
  static TextStyle priceWords(AppTextStyles t, Color on) =>
      t.body.copyWith(height: 21 / 15, color: on);
  static TextStyle price(AppTextStyles t) => t.title.copyWith(
    fontSize: 42,
    height: 50 / 42,
    letterSpacing: -1.4,
    color: AppMarket.ink(t),
  );
  static TextStyle priceName(AppTextStyles t) => t.buttonSmall.copyWith(
    height: 21 / 15,
    letterSpacing: 0,
    color: AppMarket.ink(t),
  );

  static const effectTop = AppSpacing.s12;
  static const effectPad = EdgeInsets.fromLTRB(12, 12, 16, 12);
  static const effectTile = Size(60, 68);
  static const effectPhoto = 52.0;
  static const effectGap = AppSpacing.s12;
  static const effectLineTop = AppSpacing.s4;
  static const effectPill = EdgeInsets.symmetric(horizontal: 10, vertical: 5);
  static TextStyle effectName(AppTextStyles t) =>
      AppMarket.name(t).copyWith(height: 19 / 14);
  static TextStyle effectWords(AppTextStyles t, Color on) =>
      AppMarket.place(t).copyWith(letterSpacing: 0, color: on);
  static TextStyle effectWas(AppTextStyles t) => t.priceWas;
  static TextStyle effectNow(AppTextStyles t) => AppRepair.price(t);

  static const toggleIcon = AppSize.iconTab;
  static const toggleGap = AppSpacing.s4;
  static TextStyle toggle(AppTextStyles t) => AppRepair.chosenName(t);

  static const workSide = 18.0;
  static const workLine = 50.0;
  static const workPad = 14.0;
  static const workGap = AppSpacing.s16;
  static const workTotal = 60.0;
  static TextStyle work(AppTextStyles t) =>
      t.body.copyWith(height: 21 / 15, color: AppMarket.quiet(t));
  static TextStyle workAmount(AppTextStyles t, Color on) =>
      t.buttonSmall.copyWith(height: 21 / 15, letterSpacing: 0, color: on);
  static TextStyle workName(AppTextStyles t) => AppRepair.pricedName(t);
  static TextStyle total(AppTextStyles t) => AppRepair.barTotal(t);

  static const notesTop = 14.0;
  static const notesPad = EdgeInsets.symmetric(horizontal: 18, vertical: 16);
  static const notesGap = AppSpacing.s12;
  static const notesIcon = AppSize.icon;
  static const notesIconGap = AppSpacing.s12;
  static TextStyle note(AppTextStyles t) => AppRepair.hint(t);

  /// The quiet button under, or on a low screen beside, the one at the foot.
  static const under = AppSize.minTap;
  static const underTop = AppSpacing.s8;
  static const underPad = EdgeInsets.symmetric(horizontal: 16);
  static TextStyle underWords(AppTextStyles t) => AppRepair.chosenName(t);

  /// The light button beside it.
  static const besideGap = AppSpacing.s12;
  static const besidePad = EdgeInsets.symmetric(horizontal: AppSpacing.s12);
  static TextStyle besideWords(AppTextStyles t, {required bool on}) => t.button
      .copyWith(color: on ? AppMarket.ink(t) : AppRepair.small(t).color);

  // ── Book pickup ────────────────────────────────────────────────────────────
  static const mode = 100.0;
  static const modePad = EdgeInsets.fromLTRB(14, 14, 12, 14);
  static const modeTile = 40.0;
  static const modeTileR = BorderRadius.all(Radius.circular(14));
  static const modeIcon = 22.0;
  static Color modeGround(AppColors c) => AppCart.photoGround(c).colors.first;
  static const modeWordsTop = AppSpacing.s12;
  static const modeTick = 24.0;
  static const modeTickIcon = 14.0;
  static TextStyle modeWords(AppTextStyles t) => t.buttonSmall.copyWith(
    height: 20 / 15,
    letterSpacing: 0,
    color: AppMarket.ink(t),
  );

  static const field = 62.0;
  static const fieldR = AppRadius.cardR;
  static const fieldPad = EdgeInsets.symmetric(horizontal: 16, vertical: 8.5);
  static const fieldGap = 10.0;

  /// Between "+91" and the number.
  static const fieldBeforeGap = 6.0;
  static const fieldNameTop = 2.0;
  static const fieldWrongTop = AppSpacing.s4;
  static TextStyle fieldName(AppTextStyles t) =>
      AppMarket.distance(t).copyWith(fontSize: 12.5, height: 18 / 12.5);
  static TextStyle fieldTyped(AppTextStyles t) =>
      t.body.copyWith(fontSize: 16, height: 24 / 16, color: AppMarket.ink(t));
  static TextStyle fieldBefore(AppTextStyles t) =>
      fieldTyped(t).copyWith(color: AppMarket.quiet(t));
  static TextStyle fieldHint(AppTextStyles t) =>
      fieldTyped(t).copyWith(color: AppMarket.hint(t).color);
  static TextStyle fieldWrong(AppTextStyles t, Color on) =>
      AppMarket.distance(t).copyWith(color: on);

  /// How strongly something is drawn that is over and cannot be chosen.
  static const closed = 0.4;

  static const day = Size(66, 72);
  static const dayR = AppRadius.panelR;
  static const daySide = 6.0;
  static const dayGap = AppSpacing.s8;
  static TextStyle dayName(AppTextStyles t, Color on) =>
      AppMarket.distance(t).copyWith(height: 20 / 13, color: on);
  static TextStyle dayDate(AppTextStyles t, Color on) =>
      t.label.copyWith(height: 20 / 14, letterSpacing: 0, color: on);

  static const slot = 52.0;
  static const slotR = AppRadius.cardR;
  static const slotGap = 10.0;
  static const slotSide = AppSpacing.s8;
  static TextStyle slotWords(AppTextStyles t, Color on) =>
      t.buttonSmall.copyWith(letterSpacing: 0, color: on);

  static const storesTop = 14.0;
  static const storeLeast = 76.0;
  static const storePad = EdgeInsets.symmetric(horizontal: 18, vertical: 16);
  static const storeGap = AppSpacing.s12;
  static const storeLineTop = 2.0;
  static TextStyle storeName(AppTextStyles t) => AppRepair.pricedName(t);
  static TextStyle storeText(AppTextStyles t) => AppRepair.hint(t);

  // ── The request ────────────────────────────────────────────────────────────
  static LinearGradient bookedGround(AppColors c) => AppRepair.promises(c);
  static const booked = 'assets/illustrations/welcome/item_check.webp';
  static const bookedPicture = 74.0;
  static const bookedPad = EdgeInsets.fromLTRB(14, 16, 18, 16);
  static const bookedGap = AppSpacing.s12;
  static const bookedTextTop = 2.0;
  static TextStyle bookedTitle(AppTextStyles t) =>
      AppRepair.section(t).copyWith(height: 28 / 22);
  static TextStyle bookedText(AppTextStyles t) => AppRepair.hint(t);

  static const cardsGap = 14.0;
  static const stepsPad = EdgeInsets.all(18);
  static const mark = 26.0;
  static const markIcon = AppSize.iconSm;
  static const markLine = 2.0;
  static const markJoin = 10.0;
  static const markJoinGap = 3.0;
  static const markGap = 14.0;

  /// Between two steps whose words are higher than their marks.
  static const stateFoot = AppSpacing.s8;
  static TextStyle state(AppTextStyles t, {required bool reached}) =>
      t.body.copyWith(
        height: 21 / 15,
        color: reached ? AppMarket.ink(t) : AppMarket.quiet(t),
      );
  static TextStyle stateNow(AppTextStyles t) =>
      state(t, reached: true).copyWith(fontWeight: FontWeight.w600);

  static const deviceTile = AppRepair.pricedTile;
  static const deviceTileR = AppRepair.pricedTileR;
  static const devicePhoto = 66.0;
  static const devicePad = EdgeInsets.fromLTRB(14, 14, 18, 14);
  static const deviceGap = 14.0;
  static const deviceLineTop = 3.0;
  static const devicePrices = AppSpacing.s20;
  static TextStyle deviceName(AppTextStyles t) => AppRepair.pricedName(t);
  static TextStyle deviceWords(AppTextStyles t) => AppMarket.hint(t);
  static TextStyle finalPrice(AppTextStyles t, Color on) =>
      total(t).copyWith(color: on);

  static const factSide = 18.0;
  static const fact = 52.0;
  static const factPad = 15.0;
  static const factName = 96.0;
  static const factFoot = AppSpacing.s4;
  static TextStyle factWords(AppTextStyles t) =>
      t.body.copyWith(height: 21 / 15, color: AppMarket.quiet(t));
  static TextStyle factText(AppTextStyles t) =>
      t.bodyStrong.copyWith(height: 21 / 15, color: AppMarket.ink(t));

  static const cancel = 56.0;
  static TextStyle cancelWords(AppTextStyles t, Color on) =>
      t.buttonSmall.copyWith(letterSpacing: 0, color: on);
}
