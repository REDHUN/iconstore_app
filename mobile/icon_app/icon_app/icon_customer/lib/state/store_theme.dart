import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener, Color;

import '../repositories/shop_repository.dart';
import '../screens/shop/models/home_layout_model.dart';
import '../theme/theme.dart';

/// The colours the shop has switched on in Odoo under App Theme, or null for
/// the app's own.
///
/// It asks for itself, and not through the Store's page: the app may open on
/// Marketplace or Repair, and those wear the theme as well. It asks while
/// somebody listens, which is as long as the app is on screen, and stops while
/// the app is in the background.
class StoreTheme extends ValueNotifier<AppColors?> {
  StoreTheme(this._repository) : super(null);

  final ShopRepository _repository;

  AppLifecycleListener? _app;
  Timer? _next;
  Map<String, dynamic>? _theme;

  /// As long as the Store's page is good for.
  static const every = Duration(seconds: HomeLayoutResponse.usualTtl);

  @override
  void addListener(VoidCallback listener) {
    final first = !hasListeners;
    super.addListener(listener);
    if (!first) return;
    _app = AppLifecycleListener(
      onResume: () => unawaited(refresh()),
      onPause: () => _next?.cancel(),
    );
    unawaited(_start());
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) _rest();
  }

  /// The one kept on the phone first, so that a second start, and a start with
  /// no internet, is in the shop's colours from the first page on.
  Future<void> _start() async {
    _wear(await _repository.keptAppTheme());
    await refresh();
  }

  /// Asks the shop. No answer, or one from a server that knows no themes,
  /// changes nothing.
  Future<void> refresh() async {
    _next?.cancel();
    try {
      final answer = await _repository.fetchAppTheme();
      if (answer.containsKey('theme')) {
        final theme = answer['theme'];
        final next = theme is Map ? Map<String, dynamic>.from(theme) : null;
        if (!mapEquals(next, _theme)) {
          _wear(next);
          await _repository.keepAppTheme(next);
        }
      }
    } catch (_) {
      // What the app wears now, then.
    }
    _next?.cancel();
    if (hasListeners) _next = Timer(every, () => unawaited(refresh()));
  }

  void _wear(Map<String, dynamic>? theme) {
    _theme = theme;
    value = theme == null ? null : colorsOf(theme);
  }

  /// A colour that is missing or cannot be read is the app's own.
  @visibleForTesting
  static AppColors? colorsOf(Map<String, dynamic> theme) {
    const own = AppThemeColors.own;
    Color color(String key, Color otherwise) {
      final color = AppPalette.tryHex(theme[key]);
      return color == null || color.a < 1 ? otherwise : color;
    }

    return AppThemeColors.of(
      main: color('main_color', own.actionPrimary),
      accent: color('accent_color', own.accent),
      page: color('page_color', own.pageGround),
      text: color('text_color', own.textPrimary),
    );
  }

  void _rest() {
    _app?.dispose();
    _app = null;
    _next?.cancel();
  }

  @override
  void dispose() {
    _rest();
    super.dispose();
  }
}
