import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../common.dart' show AppHaptics;

/// ─────────────────────────────────────────────────────────────────────────────
/// Navigation chrome: the service switcher, the app header, the search bar and
/// the bottom bar. All presentational — the owning screen supplies the state
/// and the callbacks.
///
/// Each of these is now a thin adapter over the component in
/// `lib/ui/components/`: the chrome keeps the API the screens already call, and
/// the component owns what it looks like. That is what lets the whole app
/// re-theme from `lib/theme/app_palette.dart` without a screen-level edit.
/// ─────────────────────────────────────────────────────────────────────────────

/// How much taller the header's chrome is than its design size.
///
/// One figure for the switcher, the search bar and the collapsing header that
/// reserves room for both: measured off the same 14.5sp body size and capped
/// at 1.6x, so the three can never disagree about how tall the header is and
/// leave the sliver a pixel short. Past 1.6x an ever-taller header costs more
/// of the page than it returns.
double chromeScale(BuildContext context) =>
    (MediaQuery.textScalerOf(context).scale(14.5) / 14.5).clamp(1.0, 1.6);

/// Whether the Buy / Sell / Repair service switcher is shown.
///
/// Hidden for now at the customer's request. Flip this back to `true` to
/// bring the segmented control back in the Store header and in [ServiceBar];
/// nothing else has to change.
const bool kShowServiceSwitcher = false;

/// The three service modes the app is organised around.
/// The label on each is the *verb*, not the department: Buy / Sell / Repair.
/// "Store" and "Marketplace" named the shelves from the inside — a shopper
/// reads three nouns and has to work out which one sells them a phone. The
/// bronze word in the header still names the service, so nothing is lost.
enum IconService {
  store('Buy', Icons.shopping_cart_outlined, Icons.shopping_cart_rounded),
  marketplace('Sell', Icons.currency_rupee_rounded, Icons.currency_rupee),
  repair('Repair', Icons.handyman_outlined, Icons.handyman_rounded);

  const IconService(this.label, this.icon, this.activeIcon);

  final String label;
  final IconData icon;
  final IconData activeIcon;

  /// The bronze word that sits beside the mark in the header for this service.
  String get wordmark => switch (this) {
    IconService.store => 'STORE',
    IconService.marketplace => 'MARKETPLACE',
    IconService.repair => 'REPAIR',
  };
}

/// Compact segmented control: Store | Marketplace | Repair.
///
/// One black pill slides between the three tabs rather than three pills fading
/// in and out, so the switch reads as a single control and the eye follows the
/// movement. [SegmentedSwitcher] is the thing that draws it; this keeps the
/// index-based API the shell and the home screen already call.
class IconServiceSwitcher extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int> onSelect;

  const IconServiceSwitcher({
    super.key,
    required this.activeIndex,
    required this.onSelect,
  });

  /// The control's total height at normal text size, exposed so a sliver
  /// header can size itself. [heightOf] is what it actually measures.
  static const height = AppSize.control;

  /// The control's height at the current text scale.
  ///
  /// Capped at 1.6x, matching [IconSearchBar] and the collapsing header, so
  /// the three cannot disagree about how tall the header is.
  static double heightOf(BuildContext context) => height * scaleOf(context);

  /// The text scale the control lays itself out at, clamped.
  static double scaleOf(BuildContext context) => chromeScale(context);

  @override
  Widget build(BuildContext context) {
    const services = IconService.values;
    final active = activeIndex.clamp(0, services.length - 1);

    return SegmentedSwitcher(
      semanticGroupLabel: 'Service',
      accentSelectedIcon: true,
      height: heightOf(context),
      selectedIndex: active,
      onChanged: (i) {
        if (i != active) AppHaptics.tap();
        onSelect(i);
      },
      items: [
        for (final s in services) SegmentItem(label: s.label, icon: s.icon),
      ],
    );
  }
}

/// The app header: the iCON mark, a hairline divider, the bronze service word,
/// and the notification / cart / profile actions.
///
/// The mark carries the "iCON" wordmark, so the word beside it is only what
/// follows — STORE, MARKETPLACE, REPAIR — set in the accent as part of the
/// lockup rather than as a word running on from the mark.
class IconAppHeader extends StatelessWidget {
  final String title;
  final IconData markIcon;

  final int notificationCount;
  final int cartCount;

  /// Shows an unread dot on the bell without a number on it.
  final bool hasNotifications;

  final VoidCallback? onNotifications;
  final VoidCallback? onCart;
  final VoidCallback? onProfile;

  const IconAppHeader({
    super.key,
    required this.title,
    this.markIcon = Icons.storefront_rounded,
    this.notificationCount = 0,
    this.hasNotifications = false,
    this.cartCount = 0,
    this.onNotifications,
    this.onCart,
    this.onProfile,
  });

  /// The header's content height, exposed so a sliver can size itself.
  static const height = AppSize.minTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = title.startsWith('iCON ') ? title.substring(5).trim() : title;

    return SizedBox(
      height: height,
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Image.asset(
                  'assets/branding/icon_logo.png',
                  height: AppSize.logo,
                  filterQuality: FilterQuality.high,
                  color: colors.textPrimary,
                  semanticLabel: 'iCON',
                ),
                if (label.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.s12),
                  Flexible(
                    // Read as the word, not as five letters: some screen
                    // readers spell an all-caps string out.
                    child: Semantics(
                      header: true,
                      label: label,
                      excludeSemantics: true,
                      child: Text(
                        label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        // Set in the same ink as the mark and separated by
                        // tracking alone. A divider and a bronze word made the
                        // service read as a second, competing title; wide
                        // letterspacing at the mark's own weight makes
                        // "iCON STORE" one lockup, which is what it is.
                        style: context.text.eyebrow.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 3.2,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onNotifications != null)
            IconCircleButton(
              icon: Icons.notifications_none_rounded,
              semanticLabel: notificationCount > 0
                  ? 'Notifications, $notificationCount unread'
                  : 'Notifications',
              dot: hasNotifications || notificationCount > 0,
              onPressed: onNotifications,
            ),
          if (onCart != null) ...[
            const SizedBox(width: AppSpacing.s8),
            IconCircleButton(
              icon: Icons.shopping_bag_outlined,
              semanticLabel: cartCount > 0
                  ? 'Cart, $cartCount items'
                  : 'Cart, empty',
              count: cartCount > 0 ? cartCount : null,
              onPressed: onCart,
            ),
          ],
          if (onProfile != null) ...[
            const SizedBox(width: AppSpacing.s8),
            IconCircleButton(
              icon: Icons.person_outline_rounded,
              semanticLabel: 'Account',
              onPressed: onProfile,
            ),
          ],
        ],
      ),
    );
  }
}

/// The search bar: 48 dp, white, hairline border, search glyph, filter button.
///
/// When [readOnly] it is a button that opens the search screen. The hint is
/// one fixed phrase: it used to cycle through [suggestions], which put motion
/// on the busiest control of the screen and meant the field read differently
/// every time someone looked at it.
class IconSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final VoidCallback? onFilter;
  final VoidCallback? onClear;
  final VoidCallback? onVoice;

  /// Overrides the filter button's fill, for a field on the navy masthead.
  final Color? filterColor;

  final int filterCount;
  final bool readOnly;
  final bool autofocus;

  /// The hint. Only the first is shown; the list is kept so the call sites
  /// that pass one do not all have to change at once.
  final List<String> suggestions;

  const IconSearchBar({
    super.key,
    this.controller,
    this.onSubmitted,
    this.onChanged,
    this.onTap,
    this.onFilter,
    this.onClear,
    this.onVoice,
    this.filterColor,
    this.filterCount = 0,
    this.readOnly = false,
    this.autofocus = false,
    this.suggestions = const ['Search phones, brands, models'],
  });

  /// The bar's height at normal text size, exposed so a sliver header can size
  /// itself.
  static const height = AppSize.control;

  /// The bar's height at the text scale in [context].
  ///
  /// A fixed 48 sliced the hint's descenders off at a large text setting, and
  /// the filter glyph with it. The bar grows with the type it contains — and
  /// stops growing at 1.6x, past which an ever-taller search field costs more
  /// of the page than it returns.
  static double heightOf(BuildContext context) => height * chromeScale(context);

  @override
  Widget build(BuildContext context) {
    return SearchField(
      controller: controller,
      hint: suggestions.isEmpty
          ? 'Search phones, brands, models'
          : suggestions.first,
      readOnly: readOnly,
      autofocus: autofocus,
      onTap: onTap,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onClear: onClear,
      onFilter: onFilter,
      onVoice: onVoice,
      filterColor: filterColor,
      activeFilterCount: filterCount,
    );
  }
}

/// A bottom navigation destination.
class IconNavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final int badge;

  const IconNavItem({
    required this.label,
    required this.icon,
    IconData? activeIcon,
    this.badge = 0,
  }) : activeIcon = activeIcon ?? icon;
}

/// The bottom bar: Shop, Wishlist, Sell, Account.
///
/// Every tab is the same width and carries its own label, always. The earlier
/// bar named only the selected tab and let its pill grow, so the four other
/// targets shifted sideways on every switch and a shopper had to recognise
/// four unlabelled glyphs — a tag, a spanner and a rupee sign are not
/// self-evident. Fixed slots mean a tab is always in the same place, which is
/// what makes a bottom bar fast.
///
/// [AppBottomNav] draws it: a white bar with a hairline top, no shadow, and a
/// `surfaceSelected` pill behind the destination you are on.
class IconBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<IconNavItem> items;

  const IconBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return AppBottomNav(
      selectedIndex: currentIndex,
      onChanged: (i) {
        if (i != currentIndex) AppHaptics.tap();
        onSelect(i);
      },
      destinations: [
        for (final item in items)
          NavDestination(
            icon: item.icon,
            selectedIcon: item.activeIcon,
            label: item.label,
            count: item.badge > 0 ? item.badge : null,
          ),
      ],
    );
  }
}
