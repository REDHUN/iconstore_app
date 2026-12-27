import 'dart:ui' show Color;

import 'app_colors.dart';

/// A phone drawn by the app itself: its body from light to dark, and its frame.
typedef DrawnPhone = ({Color light, Color dark, Color edge});

/// ─────────────────────────────────────────────────────────────────────────────
/// The only file in the app allowed to contain a raw colour value.
///
/// Everything else — screens, widgets, illustrations, even the rest of
/// `lib/theme/` — asks for a *semantic role* on [AppColors] instead
/// (`context.colors.textSecondary`), never for a hex. That is what makes a
/// re-brand a one-file edit: add a palette here, point the theme at it, and
/// every screen follows with no screen-level change.
///
/// A CI step (`tool/check_theme_tokens.sh`) fails the build if `Color(0x` or a
/// Material `Colors.*` reference appears in `lib/` outside this directory.
///
/// The one exception, by design: product colour swatches ("iPhone Pink",
/// "Galaxy Green") are **data from the API**, not theme. They arrive as hex
/// strings and are parsed by [AppPalette.fromHex].
/// ─────────────────────────────────────────────────────────────────────────────
class AppPalette {
  const AppPalette._();

  // ── Onyx & silver ──────────────────────────────────────────────────────────
  // White surfaces, black primary actions, cool neutral greys, one bronze
  // accent. Product photos get the space; separation comes from hairlines and
  // air, never from a drop shadow.

  // These raw values are public for one reason only: the deprecated
  // `AppTokens` / `LegacyColors` / `IconPalette` aliases in `lib/core/` are
  // `static const`, so they cannot read a role off a palette instance. They
  // bridge the old screens onto the new palette until each screen is migrated
  // to `context.colors`, and they go when the last alias does.
  //
  // Do not reference them from new code. Ask for a role.

  static const onyx = Color(0xFF0A0A0B);
  static const onyxSoft = Color(0xFF111112);
  static const onyxPressed = Color(0xFF26262A);
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF000000);
  static const silver05 = Color(0xFFF5F5F7);
  static const silver10 = Color(0xFFF2F2F5);
  static const silver20 = Color(0xFFECECF0);
  static const silver30 = Color(0xFFE5E5EA);
  static const silver40 = Color(0xFFD1D1D6);
  static const grey40 = Color(0xFF8E8E95);
  static const grey55 = Color(0xFF6E6E76);
  static const grey65 = Color(0xFF5C5C63);
  static const greyOnInverse = Color(0xFFA1A1A8);
  static const bronze = Color(0xFF8A6A3B);
  static const champagne = Color(0xFFB08D57);
  static const bronzeWash = Color(0xFFFAF7F2);
  static const green = Color(0xFF0B7A55);
  static const greenWash = Color(0xFFE8F3EE);
  static const red = Color(0xFFB42318);
  static const redWash = Color(0xFFFDECEA);
  static const amber = Color(0xFFB45309);
  static const amberWash = Color(0xFFFDF4E6);
  static const shimmerHigh = Color(0xFFF7F7FA);

  // Translucent values. None of these is a drop shadow — the redesign has no
  // shadows but two, under the hero card and the product photo; the rest are
  // scrims, washes and one map-pin shadow that sits on a Google map rather than
  // on app chrome.
  static const transparent = Color(0x00000000);
  static const white60 = Color(0x99FFFFFF);
  static const white86 = Color(0xDBFFFFFF);
  static const inkWash12 = Color(0x1F0A0A0B);
  static const inkWash26 = Color(0x420A0A0B);
  static const inkWash40 = Color(0x660A0A0B);
  static const inkWash54 = Color(0x8A0A0A0B);
  static const mapPinShadow = Color(0x47000000);
  static const heroShadow = Color(0x59000000);

  /// The splash. The ground is written twice more, where the phone draws its
  /// own first screen: see [AppSplash].
  static const splashGround = Color(0xFFF6F9FE);
  static const splashTrack = Color(0xFFDCE6F7);
  static const splashMark = Color(0xFFF5651D);

  /// The welcome screens.
  static const welcomeTop = Color(0xFFE9F0FC);
  static const welcomeFoot = Color(0xFFDCE7FA);
  static const welcomeDot = Color(0xFFC9D5EA);

  // The login page: the foot of the round light, and on the panel the labels,
  // the small icons and a box that has its digit.
  static const loginLight = Color(0xFFDCE8FC);
  static const loginLabel = Color(0xFF37435E);
  static const loginMark = Color(0xFF2459A6);
  static const loginDigit = Color(0xFFF1F6FE);

  /// Behind a phone in the cart, over [loginDigit].
  static const cartPhotoTop = Color(0xFFE3ECFC);

  /// Behind the picture of a repair service.
  static const repairTile = Color(0xFFEDF3FE);

  /// A repair service that has been chosen, and the card with the two promises.
  static const repairChosen = Color(0xFFF3F7FF);
  static const repairPromiseFrom = Color(0xFFD4E3FB);
  static const repairPromiseTo = Color(0xFFE8F0FD);

  /// The Seller hub: "Renew", the number of chats, the words on both, and the
  /// second line of the peach card.
  static const sellerRenew = Color(0xFFFFE9DB);
  static const sellerCount = Color(0xFFFFE3D2);
  static const sellerRenewWords = Color(0xFF9A3208);
  static const sellerCashLine = Color(0xFF5A3B25);

  /// The Marketplace: its cards, its filters, its map. What it shares with the
  /// light header and the welcome screens has its name there; see [AppMarket].
  static const marketShadow = Color(0xFF2654A0);
  static const marketRule = Color(0xFFE6EDF9);
  static const marketPhoto = Color(0xFFEAF1FD);
  static const marketPapers = Color(0xFF1C5A47);
  static const marketSellFrom = Color(0xFFC9DBFA);
  static const marketSellTo = Color(0xFFE6EFFE);
  static const marketPinPhoto = Color(0xFFE6EEFC);

  /// The page of one ad: the top of the blue behind the phone, the card with the
  /// advice, and the card of an ad with its bill or its box.
  static const marketStageTop = Color(0xFFC3D6F7);
  static const marketSafeFrom = Color(0xFFD9E6FC);
  static const marketPapersWash = Color(0xFFE6F3EE);
  static const conditionLikeNew = Color(0xFF1F9D6B);
  static const conditionGood = Color(0xFF3E7BE0);
  static const conditionFair = Color(0xFFF5A11D);
  static const conditionRepair = Color(0xFFD9432F);

  /// A panel on a dark ground, for the dark palette to come.
  static const darkPanel = Color(0xFF1A1A1D);

  /// The shipping palette.
  static const onyxSilverLight = AppColors(
    brightness: AppBrightness.light,
    actionPrimary: onyx,
    actionPrimaryPressed: onyxPressed,
    onActionPrimary: white,
    surface: white,
    pageGround: white,
    headerGround: white,
    surfaceMuted: silver05,
    surfaceSelected: silver10,
    surfaceInverse: onyxSoft,
    inverseGroundEnd: onyx,
    borderHairline: silver20,
    border: silver30,
    borderStrong: silver40,
    textPrimary: onyx,
    textSecondary: grey65,
    textTertiary: grey55,
    textDisabled: grey40,
    textOnInverse: white,
    textOnInverseMuted: greyOnInverse,
    accent: bronze,
    accentSoft: champagne,
    accentWash: bronzeWash,
    success: green,
    successWash: greenWash,
    danger: red,
    dangerWash: redWash,
    warning: amber,
    warningWash: amberWash,
    scrim: inkWash40,
    illustrationInk: onyxSoft,
    shimmerBase: silver20,
    shimmerHighlight: shimmerHigh,
  );

  // ── Cobalt ─────────────────────────────────────────────────────────────────
  // The proof that the token layer holds: the same role names, a different
  // brand. Reachable from the debug palette switch only
  // (`AppThemeScope.of(context).cycle()`), never shipped. If a screen ever
  // needs a screen-level edit to look right under this palette, that screen is
  // still reading a value it should be reading as a role.

  static const _cobalt = Color(0xFF1B3BAF);
  static const _cobaltPressed = Color(0xFF16318F);
  static const _cobaltInk = Color(0xFF0B1437);
  static const _cobaltTint05 = Color(0xFFF4F6FD);
  static const _cobaltTint10 = Color(0xFFEDF1FC);
  static const _cobaltTint20 = Color(0xFFE2E8F7);
  static const _cobaltTint30 = Color(0xFFD5DDF2);
  static const _cobaltTint40 = Color(0xFFB9C5E6);
  static const _cobaltGrey40 = Color(0xFF8891AF);
  static const _cobaltGrey55 = Color(0xFF606885);
  static const _cobaltGrey65 = Color(0xFF515A77);
  static const _teal = Color(0xFF0E7490);

  static const cobaltLight = AppColors(
    brightness: AppBrightness.light,
    actionPrimary: _cobalt,
    actionPrimaryPressed: _cobaltPressed,
    onActionPrimary: white,
    surface: white,
    pageGround: white,
    headerGround: white,
    surfaceMuted: _cobaltTint05,
    surfaceSelected: _cobaltTint10,
    surfaceInverse: _cobaltInk,
    inverseGroundEnd: Color(0xFF070D24),
    borderHairline: _cobaltTint20,
    border: _cobaltTint30,
    borderStrong: _cobaltTint40,
    textPrimary: _cobaltInk,
    textSecondary: _cobaltGrey65,
    textTertiary: _cobaltGrey55,
    textDisabled: _cobaltGrey40,
    textOnInverse: white,
    textOnInverseMuted: Color(0xFF9FA9C8),
    accent: _teal,
    accentSoft: Color(0xFF3BA9C4),
    accentWash: Color(0xFFE6F4F8),
    success: green,
    successWash: greenWash,
    danger: red,
    dangerWash: redWash,
    warning: amber,
    warningWash: amberWash,
    scrim: Color(0x660B1437),
    illustrationInk: _cobaltInk,
    shimmerBase: _cobaltTint20,
    shimmerHighlight: Color(0xFFF7F9FE),
  );

  // ── Cerulean Blue & Papaya Coral (Concept 15) ───────────────────────────────
  static const _cerulean = Color(0xFF0B4F71);
  static const _ceruleanPressed = Color(0xFF083D58);
  static const _ceruleanBright = Color(0xFF169BD7);
  static const _ceruleanInk = Color(0xFF0A2533);
  static const _ceruleanTint05 = Color(0xFFF5F8FA);
  static const _ceruleanTint10 = Color(0xFFEDF3F7);
  static const _ceruleanTint20 = Color(0xFFE2EAF0);
  static const _ceruleanTint30 = Color(0xFFCBD8E2);
  static const _ceruleanTint40 = Color(0xFFB4C6D4);
  static const _ceruleanGrey40 = Color(0xFF8DA0AE);
  static const _ceruleanGrey55 = Color(0xFF607585);
  static const _ceruleanGrey65 = Color(0xFF4A6070);
  static const _papayaCoral = Color(0xFFF9632B);
  static const _papayaWash = Color(0xFFFFF1EB);

  static const ceruleanCoralLight = AppColors(
    brightness: AppBrightness.light,
    actionPrimary: _cerulean,
    actionPrimaryPressed: _ceruleanPressed,
    onActionPrimary: white,
    surface: white,
    pageGround: white,
    headerGround: white,
    surfaceMuted: _ceruleanTint05,
    surfaceSelected: _ceruleanTint10,
    surfaceInverse: _cerulean,
    inverseGroundEnd: _ceruleanInk,
    borderHairline: _ceruleanTint20,
    border: _ceruleanTint30,
    borderStrong: _ceruleanTint40,
    textPrimary: _ceruleanInk,
    textSecondary: _ceruleanGrey65,
    textTertiary: _ceruleanGrey55,
    textDisabled: _ceruleanGrey40,
    textOnInverse: white,
    textOnInverseMuted: Color(0xFFB8D4E3),
    accent: _papayaCoral,
    accentSoft: _ceruleanBright,
    accentWash: _papayaWash,
    success: green,
    successWash: greenWash,
    danger: red,
    dangerWash: redWash,
    warning: amber,
    warningWash: amberWash,
    scrim: Color(0x660A2533),
    illustrationInk: _ceruleanInk,
    shimmerBase: _ceruleanTint20,
    shimmerHighlight: Color(0xFFF7FAFC),
  );

  // ── Midnight Navy & Tangerine (Concept 06) ─────────────────────────────────
  // A deep navy masthead over a white page, tiles on a pale navy tint, and one
  // tangerine that marks: the ring round a choice, the line under a tab, the
  // discount. Navy carries structure and authority; tangerine carries urgency
  // and is never used for body text.

  static const navy = Color(0xFF1A3263);
  static const navyPressed = Color(0xFF13244A);
  static const navyDeep = Color(0xFF16284C);
  static const navyInk = Color(0xFF111C36);
  static const navyNight = Color(0xFF0B1430);

  /// Laid over a hero picture so that white words can be read on it, and the
  /// dark glass of the search field on the masthead.
  static const night = Color(0xFF070C1C);
  static const nightGlass = Color(0x57050918);

  /// The masthead's panel, from the top of the open tab to its foot. Bluer than
  /// [navyDeep], so the tab stands out from the [night] behind it.
  static const panelLight = Color(0xFF2B4683);
  static const panelMid = Color(0xFF172953);
  static const panelFoot = Color(0xFF10162E);

  /// The light header. The two colours behind it are the shop's and come from
  /// Odoo; these are the app's own, and are drawn on top of them.
  static const headerInk = Color(0xFF0E1730);
  static const headerInkRest = Color(0xFF3A4663);
  static const headerText = Color(0xFF465069);
  static const headerMark = Color(0xFF17294D);
  static const headerOpen = Color(0xFFE8540F);
  static const headerFieldEdge = Color(0xFFC3D4F2);
  static const headerFieldText = Color(0xFF56617A);
  static const headerFieldRule = Color(0xFFC6D1E5);
  static const headerCardShadow = Color(0x3317294D);

  /// Laid over a hero picture on a light header, from the search field down.
  static const headerVeilTop = Color(0xFFF4F8FE);
  static const headerVeilCard = Color(0xFFF0F5FD);
  static const headerVeilCardFoot = Color(0xFFEDF3FC);
  static const headerVeilWords = Color(0xFFEAF1FC);
  static const headerVeilFoot = Color(0xFFE6EEFA);

  // The product stage: sky blue, paler towards the sheet, lightest behind the
  // phone. And the peach of the exchange card on the same page.
  static const stageTop = Color(0xFFCCDBF4);
  static const stageFoot = Color(0xFFF3F6FD);
  static const stageMark = Color(0xFF3D578F);
  static const exchangeFrom = Color(0xFFFEF1E7);
  static const exchangeTo = Color(0xFFFBDCC7);

  static const navyTint05 = Color(0xFFF5F7FC);
  static const navyTint10 = Color(0xFFEDF1F9);
  static const navyTint20 = Color(0xFFE4E9F3);
  static const navyTint30 = Color(0xFFD5DCEB);
  static const navyTint40 = Color(0xFFBAC4DA);
  static const navyGrey40 = Color(0xFF868FA8);
  static const navyGrey55 = Color(0xFF5F6B87);
  static const navyGrey65 = Color(0xFF4A5670);
  static const navyOnInverse = Color(0xFFC3CCDF);
  static const tangerine = Color(0xFFC2410C);
  static const tangerineSoft = Color(0xFFF4631E);
  static const tangerineWash = Color(0xFFFFF1E9);
  static const navyShimmerHigh = Color(0xFFF8FAFD);

  /// Behind a phone in the flash sale whose brand has no colour of its own.
  static const mintWash = Color(0xFFDDF0EE);

  /// The phones drawn on the steps of Shop by Budget, cheapest first. They are
  /// pictures, not roles, so no palette changes them.
  static const budgetPhones = <({DrawnPhone colors, int cameras, bool island})>[
    (
      colors: (
        light: Color(0xFFF3EBDD),
        dark: Color(0xFFDCCAB0),
        edge: Color(0xFFBCAB91),
      ),
      cameras: 1,
      island: false,
    ),
    (
      colors: (
        light: Color(0xFFCDE8DC),
        dark: Color(0xFF96C5B0),
        edge: Color(0xFF75A391),
      ),
      cameras: 2,
      island: false,
    ),
    (
      colors: (
        light: Color(0xFFFDCFAE),
        dark: Color(0xFFEE9259),
        edge: Color(0xFFC07341),
      ),
      cameras: 2,
      island: true,
    ),
    (
      colors: (
        light: Color(0xFF4A639A),
        dark: Color(0xFF1F305C),
        edge: Color(0xFF1A2747),
      ),
      cameras: 3,
      island: true,
    ),
  ];
  static const phoneShine = Color(0x4DFFFFFF);
  static const phoneRing = Color(0x59FFFFFF);
  static const phoneLens = Color(0xFF0A0F22);
  static const phoneLensLight = Color(0xFF2B3C78);
  static const phoneFlash = Color(0xFFFFF6DC);
  static const navyWash12 = Color(0x1F111C36);
  static const navyWash26 = Color(0x42111C36);
  static const navyWash54 = Color(0x8A111C36);

  static const midnightNavyTangerineLight = AppColors(
    brightness: AppBrightness.light,
    actionPrimary: navy,
    actionPrimaryPressed: navyPressed,
    onActionPrimary: white,
    surface: white,
    pageGround: white,
    headerGround: navyDeep,
    surfaceMuted: navyTint05,
    surfaceSelected: navyTint10,
    surfaceInverse: navyDeep,
    inverseGroundEnd: navyNight,
    borderHairline: navyTint20,
    border: navyTint30,
    borderStrong: navyTint40,
    textPrimary: navyInk,
    textSecondary: navyGrey65,
    textTertiary: navyGrey55,
    textDisabled: navyGrey40,
    textOnInverse: white,
    textOnInverseMuted: navyOnInverse,
    accent: tangerine,
    accentSoft: tangerineSoft,
    accentWash: tangerineWash,
    success: green,
    successWash: greenWash,
    danger: red,
    dangerWash: redWash,
    warning: amber,
    warningWash: amberWash,
    scrim: Color(0x66111C36),
    illustrationInk: navyDeep,
    shimmerBase: navyTint20,
    shimmerHighlight: navyShimmerHigh,
  );

  /// Every palette the app can be switched to, in switch order.
  static const all = <AppPaletteOption>[
    AppPaletteOption('Midnight navy & tangerine', midnightNavyTangerineLight),
    AppPaletteOption('Cerulean & coral', ceruleanCoralLight),
    AppPaletteOption('Onyx & silver', onyxSilverLight),
    AppPaletteOption('Cobalt', cobaltLight),
  ];

  /// The brand colour as a `#RRGGBB` string, for a third-party SDK that takes
  /// a colour as text rather than as a [Color] — Razorpay's checkout sheet is
  /// the only one. Derived from the palette so the payment sheet re-brands
  /// with the app instead of keeping a hex of its own.
  static String hexOf(Color c) {
    final v = c.toARGB32() & 0xFFFFFF;
    return '#${v.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  /// Parses an optional `#RRGGBB` / `#AARRGGBB` hex string **from the API**
  /// (a product colour swatch), returning [fallback] when empty or malformed.
  ///
  /// This is the only sanctioned route from a hex to a [Color] outside the
  /// palettes above, and the value has to come from data — never from a
  /// literal written in a widget.
  static Color fromHex(Object? value, Color fallback) =>
      tryHex(value) ?? fallback;

  /// The same, where a colour that is missing or cannot be read is its own case.
  static Color? tryHex(Object? value) {
    final s = '${value ?? ''}'.replaceAll('#', '').trim();
    if (s.length == 6) {
      final v = int.tryParse('FF$s', radix: 16);
      return v == null ? null : Color(v);
    }
    if (s.length == 8) {
      final v = int.tryParse(s, radix: 16);
      return v == null ? null : Color(v);
    }
    return null;
  }
}

/// A palette with the name the debug switch shows.
class AppPaletteOption {
  final String name;
  final AppColors colors;
  const AppPaletteOption(this.name, this.colors);
}
