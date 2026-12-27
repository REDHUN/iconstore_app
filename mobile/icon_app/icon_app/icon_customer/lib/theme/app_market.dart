import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_masthead.dart';
import 'app_motion.dart';
import 'app_palette.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_theme.dart';
import 'app_theme_colors.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The Marketplace: its colours, its measurements and its movement, for the list
/// and for the map.
///
/// Drawn for a screen 412 wide. The words are dark on white or on a light sky, in
/// a navy of the Marketplace's own; under a theme from Odoo they take the theme's
/// text colour. The colours that are not words are in [MarketColors].
/// ─────────────────────────────────────────────────────────────────────────────
class AppMarket {
  const AppMarket._();

  // ── Colour ─────────────────────────────────────────────────────────────────
  static const papers = AppPalette.marketPapers;

  static const _own = AppThemeColors.own;

  /// The words, and an icon that belongs to them.
  static Color ink(AppTextStyles t) =>
      t.label.color == _own.textPrimary ? AppPalette.headerInk : t.label.color!;
  static Color quiet(AppTextStyles t) => t.body.color == _own.textSecondary
      ? AppPalette.headerText
      : t.body.color!;
  static Color _faint(AppTextStyles t) => t.caption.color == _own.textTertiary
      ? AppPalette.headerFieldText
      : t.caption.color!;

  /// The dot of a condition. Null for one this app does not know, which is then
  /// shown by its word alone.
  static Color? conditionDot(Object? condition) => switch (condition) {
    'like_new' => AppPalette.conditionLikeNew,
    'good' => AppPalette.conditionGood,
    'fair' => AppPalette.conditionFair,
    'needs_repair' => AppPalette.conditionRepair,
    _ => null,
  };

  /// The foot of the sky, going over into the page.
  static LinearGradient skyFade(Color ground) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [ground.withValues(alpha: 0), ground],
  );

  // ── Type ───────────────────────────────────────────────────────────────────
  static TextStyle title(AppTextStyles t) => t.title.copyWith(
    fontSize: 30,
    height: 36 / 30,
    letterSpacing: -0.6,
    color: ink(t),
  );
  static TextStyle place(AppTextStyles t) =>
      t.label.copyWith(fontSize: 13, height: 18 / 13, color: ink(t));
  static TextStyle distance(AppTextStyles t) =>
      place(t).copyWith(fontWeight: FontWeight.w400, color: quiet(t));
  static TextStyle hint(AppTextStyles t) =>
      t.bodySmall.copyWith(color: _faint(t));
  static TextStyle typed(AppTextStyles t) =>
      t.bodySmall.copyWith(color: ink(t));
  static TextStyle filterNumber(AppTextStyles t, Color on) =>
      t.caption.copyWith(fontWeight: FontWeight.w700, color: on);
  static TextStyle chip(AppTextStyles t) => t.label.copyWith(
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    color: ink(t),
  );
  static TextStyle count(AppTextStyles t) => t.body.copyWith(
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: ink(t),
  );
  static TextStyle countPlace(AppTextStyles t) =>
      count(t).copyWith(fontWeight: FontWeight.w400, color: quiet(t));
  static TextStyle sort(AppTextStyles t) => t.label.copyWith(color: ink(t));
  static TextStyle alertWords(AppTextStyles t, Color accent) =>
      t.label.copyWith(color: accent);
  static TextStyle clear(AppTextStyles t) =>
      t.label.copyWith(fontWeight: FontWeight.w500, color: quiet(t));

  static TextStyle price(AppTextStyles t) =>
      t.price.copyWith(fontWeight: FontWeight.w600, color: ink(t));
  static TextStyle name(AppTextStyles t) => t.label.copyWith(
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    color: ink(t),
  );
  static TextStyle papersWords(AppTextStyles t) =>
      t.caption.copyWith(fontSize: 13, height: 18 / 13, color: papers);
  static TextStyle spec(AppTextStyles t) =>
      papersWords(t).copyWith(fontWeight: FontWeight.w400, color: _faint(t));
  static TextStyle foot(AppTextStyles t) =>
      t.caption.copyWith(fontWeight: FontWeight.w400, color: _faint(t));
  static TextStyle condition(AppTextStyles t) =>
      t.caption.copyWith(fontWeight: FontWeight.w600, color: ink(t));

  static TextStyle sellTitle(AppTextStyles t) =>
      t.sectionSmall.copyWith(fontSize: 21, height: 26 / 21, color: ink(t));
  static TextStyle sellText(AppTextStyles t) =>
      t.bodySmall.copyWith(color: quiet(t));
  static TextStyle button(AppTextStyles t, Color on) =>
      t.label.copyWith(color: on);
  static TextStyle safeTitle(AppTextStyles t) =>
      t.sectionSmall.copyWith(fontSize: 19, color: ink(t));
  static TextStyle safeText(AppTextStyles t) =>
      t.bodySmall.copyWith(color: quiet(t));

  static TextStyle sheetTitle(AppTextStyles t) =>
      t.section.copyWith(color: ink(t));
  static TextStyle choice(AppTextStyles t, {required bool chosen}) =>
      t.body.copyWith(
        fontWeight: chosen ? FontWeight.w600 : FontWeight.w400,
        color: ink(t),
      );

  /// How high one line of [style] is at this text size.
  static double line(TextStyle style, TextScaler scaler) =>
      scaler.scale(style.fontSize!) * style.height!;

  // ── The top of the page, from the foot of the tabs down ────────────────────
  /// From the foot of the tab to where its white is clear.
  static const glass = 330.0;

  /// From the foot of the tab to where the sky is gone.
  static const sky = 310.0;

  static const titleTop = 37.0;
  static const placeTop = 1.0;
  static const placeTap = AppSize.minTapText;
  static const actionsTop = 20.0;
  static const action = AppSize.minTap;

  /// The buttons stand 44 apart, so each gives up a little of its own 48.
  static const actionStep = 44.0;

  /// How far the last one reaches into the margin, so that the drawing in it and
  /// not its tap ends near the page's edge.
  static const actionOut = 10.0;
  static const placeIcon = 16.0;
  static const placeArrow = 16.0;
  static const placeBusy = 12.0;
  static const searchTop = 15.0;
  static const searchFilter = 54.0;

  /// How much smaller words may get so that they fit on their one line. Words
  /// that the phone has made larger give that up first; nothing gets smaller
  /// than it is drawn.
  static double shrink(TextStyle style, TextScaler scaler) =>
      math.min(1, style.fontSize! / scaler.scale(style.fontSize!));

  static const filterBadge = 18.0;
  static const filterBadgeOut = 11.0;
  static const chipsTop = 13.0;
  static const chipsTap = AppSize.minTap;
  static const chipHeight = AppSize.chip;
  static const chipPad = EdgeInsets.symmetric(horizontal: AppSpacing.s16);
  static const chipIcon = 16.0;
  static const chipCross = 14.0;
  static const dot = 7.0;
  static const barRowTop = 5.0;
  static const barRow = AppSize.minTap;
  static const alertRow = AppSize.minTapText;
  static const listTop = 7.0;

  static const sortIcon = 16.0;

  /// The number of phones gets this much smaller before it has a line to itself.
  static const countLeast = 0.88;
  static const alertIcon = 18.0;
  static const alertGap = 6.0;
  static const switchSegmentWidth = 42.0;
  static const switchSegmentHeight = 30.0;
  static const switchPad = 3.0;
  static const switchIcon = 17.0;

  // ── The white bar over a scrolled page ─────────────────────────────────────
  static const barTop = AppSpacing.s8;
  static const barGap = AppSpacing.s8;

  /// The buttons' own tap area adds 4 at either side of them.
  static const barFoot = 10.0;

  /// It comes when the page has been scrolled this far, and goes when it is back
  /// at the second: one number for both would let it flicker.
  static const barShowAt = 250.0;
  static const barHideAt = 200.0;
  static const barSlide = Duration(milliseconds: 260);

  /// Further than its own height, or its shadow would show at the top.
  static const barAway = Offset(0, -1.3);

  // ── The card ───────────────────────────────────────────────────────────────
  static const cardRadius = 22.0;
  static const cardR = BorderRadius.all(Radius.circular(cardRadius));
  static const gap = AppSpacing.grid;
  static const photo = 196.0;
  static const cutout = 142.0;
  static const cutoutFoot = AppSpacing.s8;
  static const pill = 26.0;
  static const pillAt = 10.0;
  static const pillPad = 10.0;
  static const pillDotGap = 6.0;
  static const heart = 34.0;
  static const heartIcon = 18.0;
  static const heartBare = 20.0;
  static const cardSide = AppSpacing.s12;
  static const priceTop = AppSpacing.s12;
  static const nameTop = 2.0;
  static const papersTop = 6.0;
  static const papersIcon = 14.0;
  static const ruleTop = 10.0;
  static const footTop = 10.0;
  static const cardFoot = 14.0;

  /// The town, the distance and the time get this much smaller before the town
  /// is cut.
  static const footLeast = 0.82;

  /// Under this much room, or over this text size, the town has a line to
  /// itself.
  static const footRoom = 145.0;
  static const footGap = 6.0;
  static const footScale = 1.15;

  /// Two lines for the name, and more of them for large text: at twice the size
  /// two lines are three words.
  static int nameLines(double scale) => scale <= footScale
      ? 2
      : scale <= 1.6
      ? 3
      : 4;

  static const railCard = 186.0;

  /// How many cards stand side by side.
  static int columns(double width) => width >= 700 ? 4 : 2;

  /// How small a picture is read to find out whether its own ground is clear.
  static const clearProbe = 64;

  /// A photo fills a box that may be wider or higher than it is, so it is read
  /// somewhat larger than the box is wide.
  static const photoRead = 1.5;

  // ── Between the phones ─────────────────────────────────────────────────────
  static const sellAfter = 4;
  static const blockGap = AppSpacing.s20;
  static const pageFoot = AppSpacing.s24;
  static const blockR = AppRadius.heroCardR;
  static const sellHeight = 168.0;
  static const sellPad = EdgeInsets.fromLTRB(20, 20, 0, 14);
  static const sellTextTop = AppSpacing.s4;
  static const sellButtonTop = AppSpacing.s16;
  static const sellButton = AppSize.iconCircle;
  static const sellButtonPad = EdgeInsets.symmetric(horizontal: 20);
  static const sellPicture = Size(252, 180);
  static const sellPictureTop = 14.0;

  /// The file has clear room round the two people.
  static const sellPictureOut = 24.0;
  static const sellPeople = 196.0;
  static const sellWidth = 372.0;
  static const sellLightRadius = 129.0;

  /// The middle of the pale shape, from the right edge and the top of the card.
  static const sellLightAt = Offset(95, 142);

  static const safePad = EdgeInsets.fromLTRB(14, 18, 16, 18);
  static const safePicture = Size(86, 100);
  static const safeGap = AppSpacing.s12;
  static const safeLineTop = 6.0;
  static const safeTick = AppSize.iconSm;

  // ── The sheet of choices ───────────────────────────────────────────────────
  static const sheetR = AppMasthead.sheetR;
  static const handleSize = Size(40, 4);
  static const sheetRow = 52.0;
  static const sheetHeadPad = EdgeInsets.fromLTRB(20, 20, 20, 8);
  static const sheetListPad = EdgeInsets.fromLTRB(20, 0, 20, 12);
  static const sheetShare = 0.75;
  static const sheetNotePad = EdgeInsets.fromLTRB(0, 14, 12, 14);

  // ── The map ────────────────────────────────────────────────────────────────
  static const mapStyle = 'assets/map/map_style.json';
  static const mapPanelTop = AppSpacing.s8;
  static const mapPanelFoot = 14.0;
  static const mapPanelGap = 10.0;

  /// The words beside the switch have less room than the page's own search has.
  static const mapHintLeast = 0.86;
  static const mapPanelRadius = AppRadius.heroCard;
  static const mapPanelR = BorderRadius.vertical(
    bottom: Radius.circular(mapPanelRadius),
  );
  static const mapSwitchHeight = 42.0;

  /// How much wider than the screen the circle of the chosen distance is when
  /// the map opens.
  static const mapScope = 1.25;

  /// Where the map opens without a place: on its first phone, or on India.
  static const mapPhoneZoom = 11.0;
  static const mapIndiaZoom = 4.8;

  /// Further out than this one phone's town cannot be told from the next.
  static const mapTownZoom = 8.0;

  static const scopeWidth = 2;

  /// The words under the panel, and the button that takes their place.
  static const mapPillTop = 14.0;
  static const mapPill = 36.0;
  static const mapSearch = 44.0;
  static const mapPillPad = EdgeInsets.symmetric(horizontal: AppSpacing.s16);
  static const mapPillIcon = AppSize.iconSm;
  static const mapWait = 14.0;
  static const mapWaitLine = 2.0;
  static const mapButton = 44.0;
  static const mapButtonGap = 10.0;
  static const mapButtonRule = 22.0;
  static const mapButtonIcon = AppSize.icon;
  static const mapButtonsSide = AppSpacing.s16;
  static const mapButtonsFoot = AppSpacing.s24;

  // A pin: a photo, a price and a point.
  static const pin = 44.0;
  static const pinPhoto = 36.0;
  static const pinPhotoAt = 4.0;
  static const pinSecond = 23.0;
  static const pinRing = 2.0;
  static const pinGap = 8.0;
  static const pinEnd = 14.0;
  static const pinPoint = 8.0;
  static const pinPointWidth = 14.0;
  static const pinPhone = 27.0;
  static const pinChosen = 1.1;
  static const pinShadow = 10.0;
  static const pinMostScale = 1.4;

  /// Between two pins, at the least.
  static const pinRoom = 4.0;

  /// A pin of more phones than this opens up instead of going through them.
  static const pinMany = 5;
  static const pinZoomIn = 2.0;

  /// Nearer than this the phones on one pin are at the same spot, and going
  /// nearer would not part them.
  static const pinZoomMost = 17.0;

  static TextStyle pinWords(AppTextStyles t) =>
      t.label.copyWith(letterSpacing: 0, color: ink(t));

  static const mapCard = Size(324, 144);
  static const mapCardR = AppRadius.heroR;
  static const mapCardGap = AppSpacing.s12;
  static const mapCardFoot = AppSpacing.s16;

  /// How much of the next card is seen, at the least.
  static const mapCardNext = 24.0;
  static const mapCardPhoto = 112.0;
  static const mapCardPad = EdgeInsets.fromLTRB(14, 12, 14, 12);
  static const mapCardTimeGap = AppSpacing.s8;
  static const mapCardNameTop = 2.0;
  static const mapCardWhereTop = 3.0;
  static const mapCardButtonsTop = AppSpacing.s12;
  static const mapCardButton = 36.0;
  static const mapCardButtonPad = AppSpacing.s8;
  static const mapCardIcon = AppSize.iconSm;
  static const mapCardIconGap = 6.0;
  static const mapCardButtonGap = AppSpacing.s8;
  static const mapCardDirections = 112;
  static const mapCardViewShare = 64;

  /// The card's words grow this far with the phone's text size. Larger, and the
  /// cards would leave no map above them on a small phone; the page of the phone
  /// itself has them at full size.
  static const mapMostText = 1.6;

  /// And only this far on a map lower than [mapShort].
  static const mapMostTextShort = 1.2;
  static const mapShort = 480.0;

  static TextStyle mapWhere(AppTextStyles t) => distance(t);
  static TextStyle mapCount(AppTextStyles t) => t.label.copyWith(
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    color: ink(t),
  );
  static TextStyle mapCountNumber(AppTextStyles t) =>
      mapCount(t).copyWith(fontWeight: FontWeight.w600);
  static TextStyle mapView(AppTextStyles t) => button(t, ink(t));

  /// The Google name stands this far above the cards.
  static const googleRoom = AppSpacing.s4;

  /// Kept free round the pins when all of them are shown: half a pin at the
  /// sides, and a little at the top and the foot.
  static const mapFit = Size(150, 32);
  static const mapOneZoom = 13.0;
  static const mapFitZoom = 15.0;
  static const mapLeastZoom = 3.0;
  static const mapMostZoom = 16.0;
  static const mapMove = Duration(milliseconds: 460);
  static const mapMoveCurve = AppMotion.curve;

  // ── Movement ───────────────────────────────────────────────────────────────
  static const heartPop = AppMotion.micro;
}

/// The Marketplace's colours that are not words: its sky blues, its navy buttons
/// and its orange marks.
///
/// They are the page's own for as long as the app wears its own colours. A theme
/// from Odoo moves them with it, each with the colour it belongs to: a theme that
/// only brings another accent keeps the blues.
@immutable
class MarketColors {
  /// A filled button or a chosen chip, and the words on it.
  final Color fill;
  final Color onFill;

  /// The drawings on white, and the quieter ones.
  final Color mark;
  final Color quiet;

  /// What the eye should find: the pin, the open half of the switch, a tick.
  final Color orange;
  final Color onOrange;
  final Color alert;
  final Color saved;

  /// The page under a light sky. Under a dark header, and with none, it is the
  /// app's own page.
  final Color ground;

  final Color fieldEdge;
  final Color fieldRule;
  final Color rule;
  final Color switchGround;
  final Color handle;

  /// The quiet button on a card of the map, and behind the photo on a pin.
  final Color mapCardView;
  final Color pinPhotoGround;

  /// The foot of the ground behind a phone's photo, which starts white.
  final Color photoFoot;
  final Color sellFrom;
  final Color sellTo;
  final Color shade;

  /// How far the buyer looks, drawn on the map.
  final Color scope;

  const MarketColors._({
    required this.fill,
    required this.onFill,
    required this.mark,
    required this.quiet,
    required this.orange,
    required this.onOrange,
    required this.alert,
    required this.saved,
    required this.ground,
    required this.fieldEdge,
    required this.fieldRule,
    required this.rule,
    required this.switchGround,
    required this.handle,
    required this.mapCardView,
    required this.pinPhotoGround,
    required this.photoFoot,
    required this.sellFrom,
    required this.sellTo,
    required this.shade,
    required this.scope,
  });

  factory MarketColors.of(AppColors c) {
    const own = AppThemeColors.own;
    final main = c.actionPrimary == own.actionPrimary;
    final accent = c.accent == own.accent;
    final page = c.pageGround == own.pageGround;
    final tints = main && page;
    Color tint(double t) => Color.lerp(c.surface, c.mainInk, t)!;

    return MarketColors._(
      fill: main ? AppPalette.headerMark : c.actionPrimary,
      onFill: main ? AppPalette.white : c.onActionPrimary,
      mark: main ? AppPalette.headerMark : c.mainInk,
      quiet: c.textSecondary == own.textSecondary
          ? AppPalette.headerText
          : c.textSecondary,
      orange: accent ? AppPalette.headerOpen : c.accent,
      onOrange: accent ? AppPalette.white : c.onAccent,
      alert: c.accent,
      saved: accent ? AppPalette.splashMark : c.accent,
      ground: tints ? AppPalette.splashGround : c.pageGround,
      fieldEdge: tints ? AppPalette.headerFieldEdge : c.border,
      fieldRule: tints ? AppPalette.headerFieldRule : c.border,
      rule: tints ? AppPalette.marketRule : c.borderHairline,
      switchGround: tints ? AppPalette.welcomeFoot : c.border,
      handle: tints ? AppPalette.welcomeDot : c.borderStrong,
      mapCardView: tints ? AppPalette.welcomeTop : c.surfaceSelected,
      pinPhotoGround: tints ? AppPalette.marketPinPhoto : c.surfaceSelected,
      photoFoot: main ? AppPalette.marketPhoto : tint(0.08),
      sellFrom: main ? AppPalette.marketSellFrom : tint(0.22),
      sellTo: main ? AppPalette.marketSellTo : tint(0.09),
      shade: main ? AppPalette.marketShadow : c.surfaceInverse,
      scope: main ? AppPalette.conditionGood : c.mainInk,
    );
  }

  /// Behind a phone's photo.
  LinearGradient get photoGround => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppPalette.white, photoFoot],
  );

  LinearGradient get sellGround => LinearGradient(colors: [sellFrom, sellTo]);

  /// The pale round shape behind the two people on the sell card.
  Color get sellLight => AppPalette.white.withValues(alpha: 0.5);

  Color get scopeFill => scope.withValues(alpha: 0.05);
  Color get scopeLine => scope.withValues(alpha: 0.45);
  Color get pinShade => shade.withValues(alpha: 0.28);

  List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: shade.withValues(alpha: 0.13),
      blurRadius: 26,
      offset: const Offset(0, 10),
    ),
  ];
  List<BoxShadow> get chipShadow => [
    BoxShadow(
      color: shade.withValues(alpha: 0.10),
      blurRadius: 10,
      offset: const Offset(0, 3),
    ),
  ];
}

extension MarketColorsContext on BuildContext {
  /// `context.market.orange`: the Marketplace's own colours, in the theme.
  MarketColors get market => MarketColors.of(colors);
}
