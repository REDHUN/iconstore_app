import 'package:flutter/widgets.dart';

import 'app_cart.dart';
import 'app_market.dart';
import 'app_spacing.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The pages that say that there is no connection, that something went wrong, or
/// that there is nothing yet: their measurements. Their words and their button
/// are those of the empty cart, see [AppCart].
///
/// Drawn for a screen 412 wide.
/// ─────────────────────────────────────────────────────────────────────────────
class AppStates {
  const AppStates._();

  static const side = 36.0;

  /// Over the picture, and under the button.
  static const pad = AppSpacing.s16;
  static const titleTop = 26.0;
  static const buttonTop = 26.0;

  // ── The light ──────────────────────────────────────────────────────────────
  static const light = AppCart.light;
  static const lightBoy = 230.0;

  /// In a card or a sheet.
  static const lightCompact = 150.0;

  /// With little room it gets smaller, down to this, and then it goes.
  static const lightLeast = 110.0;

  // ── The boy ────────────────────────────────────────────────────────────────
  /// From his hair to his feet, which stand on the foot of the light.
  static const boy = 244.0;

  /// The room under his feet, for the middle of his shadow.
  static const boyFoot = 6.0;
  static const shadow = Size(190, 12);
  static const shadowR = BorderRadius.all(Radius.elliptical(95, 6));
  static List<BoxShadow> shadowOf(MarketColors c, double scale) => [
    BoxShadow(
      color: c.shade.withValues(alpha: 0.22),
      blurRadius: 14 * scale,
      spreadRadius: 1,
    ),
  ];

  // ── The pictures ───────────────────────────────────────────────────────────
  static const _states = 'assets/illustrations/states';
  static const _welcome = 'assets/illustrations/welcome';

  /// Each file has some clear room round what is drawn, and not the same: these
  /// are the heights of the files that make the things about 130 high, and the
  /// boy [boy].
  static const offline = StatePicture.boy(
    '$_states/state_offline.webp',
    height: 246,
    under: 1,
  );
  static const wrong = StatePicture.boy(
    '$_welcome/welcome_4.webp',
    height: 249,
    under: 3,
  );
  static const messages = StatePicture(
    '$_states/state_messages.webp',
    height: 138,
  );
  static const bell = StatePicture('$_states/state_bell.webp', height: 144);
  static const search = StatePicture('$_states/state_search.webp', height: 142);
  static const place = StatePicture('$_states/state_place.webp', height: 146);
  static const heart = StatePicture(
    'assets/illustrations/props/item_heart.webp',
    height: 150,
  );
  static const parcel = StatePicture('$_welcome/item_parcel.webp', height: 143);
  static const tag = StatePicture('$_welcome/item_tag.webp', height: 174);
}

/// A picture of [AppStates], and how it stands in its light.
@immutable
class StatePicture {
  final String asset;

  /// How high the file is shown, with the clear room in it.
  final double height;

  /// The boy stands on the foot of his light. A thing is in the middle of its.
  final bool stands;

  /// How much clear room the file has under his feet.
  final double under;

  const StatePicture(this.asset, {required this.height})
    : stands = false,
      under = 0;

  const StatePicture.boy(
    this.asset, {
    required this.height,
    required this.under,
  }) : stands = true;

  double get light => stands ? AppStates.lightBoy : AppStates.light;

  /// How much smaller all of it is in a card or a sheet.
  double scale({required bool compact}) =>
      compact ? AppStates.lightCompact / light : 1;

  /// The light with the picture.
  Size get size =>
      Size(light, stands ? AppStates.boy + AppStates.boyFoot : light);
}
