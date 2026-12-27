import 'package:flutter/widgets.dart';

import 'app_cart.dart';
import 'app_colors.dart';
import 'app_login.dart';
import 'app_market.dart';
import 'app_palette.dart';
import 'app_product.dart';
import 'app_radius.dart';
import 'app_repair.dart';
import 'app_spacing.dart';
import 'app_theme_colors.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The Seller hub: its measurements, and what it does not share with the Repair
/// pages, whose top and sheet it wears, and the cart, whose cards it has.
///
/// Drawn for a screen 412 wide.
/// ─────────────────────────────────────────────────────────────────────────────
class AppSeller {
  const AppSeller._();

  // ── Colour ─────────────────────────────────────────────────────────────────
  static const _own = AppThemeColors.own;

  static bool _ownAccent(AppColors c) => c.accent == _own.accent;

  /// The icons on the white cards.
  static Color mark(AppColors c) => AppLogin.mark(c);

  /// "Renew", and how many chats there are to answer: a light orange, and the
  /// words on it.
  static Color renew(AppColors c) => _ownAccent(c)
      ? AppPalette.sellerRenew
      : Color.lerp(c.surface, c.accent, 0.14)!;
  static Color count(AppColors c) => _ownAccent(c)
      ? AppPalette.sellerCount
      : Color.lerp(c.surface, c.accent, 0.20)!;
  static Color renewWords(AppColors c) {
    if (_ownAccent(c)) return AppPalette.sellerRenewWords;
    return AppThemeColors.contrast(c.accent, count(c)) >= 4.5
        ? c.accent
        : c.wordsOn(count(c));
  }

  /// "Mark sold" and "Relist".
  static Color sold(AppColors c) => MarketColors.of(c).mapCardView;

  /// On the ground of the exchange: the line under "Want cash today instead?".
  static LinearGradient cashGround(AppColors c) => AppProduct.exchangeGround(c);
  static Color cashLine(AppColors c) =>
      _ownAccent(c) ? AppPalette.sellerCashLine : MarketColors.of(c).quiet;

  /// The number on the round chat button.
  static Color badge(AppColors c) => MarketColors.of(c).saved;
  static Color badgeWords(AppColors c, AppTextStyles t) =>
      _ownAccent(c) ? AppMarket.ink(t) : c.onAccent;

  /// What state an ad is in: on sale, sold, or anything else.
  static Color state(AppColors c, Object? state) => switch (state) {
    'active' => c.success,
    'sold' => c.textDisabled,
    _ => c.danger,
  };

  /// Behind the photo of an ad. Darker at the top than in the Marketplace: here
  /// it stands on white.
  static LinearGradient photoGround(AppColors c) => AppCart.photoGround(c);

  // ── The page ───────────────────────────────────────────────────────────────
  static const pageTop = AppSpacing.s20;
  static const pageFoot = AppSpacing.s24;
  static const gap = 14.0;
  static const cardR = AppMarket.cardR;

  /// Inside the Marketplace the page starts under the tabs. The open tab is a
  /// piece of the page, so the page has its colour there and only then its own.
  static const underTabs = 72.0;
  static LinearGradient ground(AppColors c, double height) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [c.pageGround, MarketColors.of(c).ground],
    stops: [0, height <= underTabs ? 1 : underTabs / height],
  );

  /// Half the size of the words above which there is room for less beside them.
  static const roomyScale = 1.3;

  /// A line that is this little too long gets a little smaller, on a narrow
  /// phone. A longer one goes on a second line.
  static const lineLeast = 0.88;

  // ── The top ────────────────────────────────────────────────────────────────
  static const chats = AppSize.iconCircle;
  static const chatsIcon = AppSize.icon;

  /// Between the round button and the edge of the page, which is as far as it is
  /// from Back to the other edge; its touch area reaches 2 further.
  static const chatsSide = AppRepair.backSide - 2;
  static const badgeSize = 18.0;

  /// From here it grows to the outside, away from the icon under it.
  static const badgeAt = Offset(chats - badgeSize - 1, 1);
  static const badgeMostText = 1.2;
  static const badgePad = EdgeInsets.symmetric(horizontal: 4);
  static TextStyle badgeNumber(AppTextStyles t, Color on) =>
      t.badge.copyWith(fontSize: 11, height: 14 / 11, color: on);

  static const profileTop = 14.0;
  static const profileFoot = AppSpacing.s4;
  static const avatar = 52.0;
  static const avatarIcon = 24.0;
  static const profileGap = 14.0;
  static const lineTop = 1.0;
  static const tick = 15.0;
  static const tickGap = 6.0;
  static TextStyle letter(AppTextStyles t, Color on) => t.button.copyWith(
    fontSize: 20,
    height: 26 / 20,
    letterSpacing: 0,
    color: on,
  );
  static TextStyle name(AppTextStyles t, Color on) => t.button.copyWith(
    fontSize: 19,
    height: 25 / 19,
    letterSpacing: -0.2,
    color: on,
  );
  static TextStyle line(AppTextStyles t, Color on) =>
      t.bodySmall.copyWith(height: 19 / 14, color: on);

  // ── What are you selling? ──────────────────────────────────────────────────
  static const sellR = AppRadius.heroCardR;
  static const sellPad = AppSpacing.s20;
  static const sellWords = 236.0;
  static const sellTextTop = AppSpacing.s4;
  static const tag = 'assets/illustrations/welcome/item_tag.webp';

  /// The file has clear room round the tag, which is 301 of its 400 high.
  static const tagHeight = 102.0;
  static const tagWidth = tagHeight * 369 / 400;
  static const tagTop = -13.0;
  static const tagRight = -15.0;

  /// What the words leave free for it.
  static const tagRoom = 64.0;
  static const fieldTop = AppSpacing.s16;
  static const field = 54.0;
  static const fieldR = AppRadius.cardR;
  static const fieldLine = AppLogin.line;
  static const fieldPad = EdgeInsets.symmetric(horizontal: 16, vertical: 12);
  static const fieldIcon = AppSize.icon;
  static const fieldGap = AppSpacing.s12;
  static const photosTop = AppSpacing.s12;
  static const photosSide = 2.0;
  static const photosIcon = 18.0;
  static const photosGap = AppSpacing.s8;
  static const continueTop = 14.0;
  static const button = AppCart.emptyButton;
  static const buttonR = AppRepair.barButtonR;
  static TextStyle sellTitle(AppTextStyles t) =>
      AppMarket.sellTitle(t).copyWith(height: 27 / 21);
  static TextStyle sellText(AppTextStyles t) => AppMarket.hint(t);
  static TextStyle fieldWords(AppTextStyles t) =>
      t.body.copyWith(height: 22 / 15, color: AppMarket.hint(t).color);
  static TextStyle photos(AppTextStyles t) => AppMarket.distance(t);
  static TextStyle photosLead(AppTextStyles t) =>
      AppMarket.place(t).copyWith(letterSpacing: 0);

  // ── Want cash today instead? ───────────────────────────────────────────────
  static const coin = 'assets/illustrations/props/item_coin.webp';
  static const cash = 84.0;
  static const cashPad = EdgeInsets.fromLTRB(14, 12, 18, 12);
  static const coinSize = 58.0;
  static const cashGap = 14.0;
  static const cashLineTop = 2.0;
  static const cashArrowGap = AppSpacing.s4;
  static const arrow = AppSize.iconTab;
  static TextStyle cashTitle(AppTextStyles t) => AppRepair.pricedName(t);
  static TextStyle cashWords(AppTextStyles t, Color on) =>
      t.bodySmall.copyWith(height: 19 / 14, color: on);

  // ── Chats and saved ads ────────────────────────────────────────────────────
  static const shortcut = 64.0;
  static const shortcutR = AppRadius.panelR;
  static const shortcutGap = 10.0;
  static const shortcutPad = EdgeInsets.symmetric(horizontal: 14, vertical: 12);
  static const shortcutIcon = AppSize.icon;
  static const shortcutIconGap = 10.0;
  static const shortcutEndGap = AppSpacing.s8;

  /// On a narrow phone, so that the two still stand side by side.
  static const shortcutTight = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 12,
  );
  static const shortcutTightGap = AppSpacing.s4;
  static const pill = 22.0;
  static const pillPad = EdgeInsets.symmetric(horizontal: 7);
  static TextStyle shortcutWords(AppTextStyles t) => AppRepair.chosenName(t);
  static TextStyle pillWords(AppTextStyles t, Color on) =>
      t.caption.copyWith(fontWeight: FontWeight.w600, color: on);

  // ── Listings ───────────────────────────────────────────────────────────────
  static TextStyle section(AppTextStyles t) => AppRepair.howTitle(t);
  static const listTop = 26.0;
  static const listGap = AppSpacing.s12;
  static const statsPad = EdgeInsets.symmetric(vertical: 14);
  static const statSide = AppSpacing.s4;
  static const statRule = 32.0;
  static TextStyle stat(AppTextStyles t) => AppRepair.barTotal(t);
  static TextStyle statWords(AppTextStyles t) => AppMarket.spec(t);

  /// The filter buttons are 40 high in a row that can be tapped 48 high.
  static const chipsTop = gap - 4;
  static const chipsFoot = gap - 4;
  static const chipGap = AppSpacing.s8;

  static const phone = 'assets/illustrations/welcome/item_phone.webp';
  static const emptyPad = EdgeInsets.fromLTRB(14, 16, 16, 16);
  static const emptyTile = Size(76, 84);
  static const emptyTileR = AppRepair.pricedTileR;

  /// The file has clear room round the phone, which is 346 of its 400 high.
  static const phoneHeight = 68.0;
  static const emptyGap = 14.0;
  static const emptyLineTop = 3.0;
  static TextStyle emptyTitle(AppTextStyles t) => AppRepair.pricedName(t);
  static TextStyle emptyText(AppTextStyles t) => AppMarket.hint(t);

  static const notePad = EdgeInsets.all(AppSpacing.s20);
  static TextStyle note(AppTextStyles t) => AppRepair.hint(t);

  // ── An ad ──────────────────────────────────────────────────────────────────
  static const adGap = AppSpacing.s12;
  static const adPad = AppSpacing.s12;
  static const photo = Size(96, 118);

  /// Beside large words, which need the room more.
  static const photoSmall = Size(76, 94);
  static const photoR = BorderRadius.all(Radius.circular(16));
  static const soldPhoto = 0.55;
  static const adWords = 14.0;
  static const priceTop = 2.0;
  static const titleTop = 2.0;
  static const badgeGap = AppSpacing.s8;

  /// One line. Large words get as many as they need, so that nobody who needs
  /// them gets less of the title.
  static int? titleLines(double scale) => scale > 1 ? null : 1;
  static const stateTop = AppSpacing.s4;
  static const dot = AppMarket.dot;
  static const dotGap = 6.0;
  static const actionsTop = 10.0;
  static const actionGap = AppSpacing.s8;
  static const action = 40.0;
  static const actionR = AppRadius.panelR;
  static const actionPad = EdgeInsets.symmetric(horizontal: 14, vertical: 8);
  static const actionWait = AppSize.iconSm;
  static const actionWaitLine = 2.0;

  /// A button that has to wait until another has been answered.
  static const actionRest = 0.5;

  /// What the touch area of a button reaches past it, above and below.
  static const actionOut = (AppSize.minTap - action) / 2;
  static TextStyle price(AppTextStyles t) =>
      AppRepair.price(t).copyWith(height: 23 / 18);
  static TextStyle title(AppTextStyles t) =>
      AppMarket.name(t).copyWith(height: 19 / 14);
  static TextStyle stateWords(AppTextStyles t) => AppMarket.spec(t);
  static TextStyle actionWords(AppTextStyles t, Color on) =>
      AppMarket.place(t).copyWith(letterSpacing: 0, color: on);
}
