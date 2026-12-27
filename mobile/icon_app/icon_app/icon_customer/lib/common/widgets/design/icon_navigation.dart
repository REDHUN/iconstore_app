import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../common.dart' show AppHaptics;

/// ─────────────────────────────────────────────────────────────────────────────
/// Navigation chrome: the service tabs, the app header, the search bar and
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
/// One figure for the tabs, the search bar and the collapsing header that
/// reserves room for them. [AppMasthead.scaleOf] works it out, so the folder
/// tabs in `lib/ui/components/` are measured with the same ruler.
double chromeScale(BuildContext context) => AppMasthead.scaleOf(context);

/// The three service modes the app is organised around, named as they are on the
/// bottom bar and in the header, so one word means one place.
enum IconService {
  store('Store', AppGlyph.store),
  marketplace('Marketplace', AppGlyph.tag),
  repair('Repair', AppGlyph.repair);

  const IconService(this.label, this.glyph);

  final String label;
  final AppGlyph glyph;

  /// The word that sits beside the mark in the header for this service.
  String get wordmark => label.toUpperCase();
}

/// The Store / Marketplace / Repair folder tabs, with [child] on the panel they
/// open.
///
/// One adapter for the Store's header and for the bar above the other two, so
/// the three services always show the same tabs in the same order.
class IconServiceTabs extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int> onSelect;

  /// The page under the tabs, when they stand directly on it.
  final Color? page;

  /// What the panel is made of; see [FolderTabs.panel].
  final Gradient? panel;

  /// Without the outline; see [FolderTabs.bare].
  final bool bare;

  /// Between the panel and what is on it; see [FolderTabs.between].
  final Widget? between;

  final Widget child;

  const IconServiceTabs({
    super.key,
    required this.activeIndex,
    required this.onSelect,
    required this.child,
    this.page,
    this.panel,
    this.bare = false,
    this.between,
  });

  @override
  Widget build(BuildContext context) => FolderTabs(
    tabs: [
      for (final s in IconService.values)
        FolderTab(label: s.label, glyph: s.glyph),
    ],
    selectedIndex: activeIndex,
    page: page,
    panel: panel,
    bare: bare,
    between: between,
    onChanged: (i) {
      if (i != activeIndex) AppHaptics.tap();
      onSelect(i);
    },
    child: child,
  );
}

/// The app header: the iCON mark, the service word, the bell and the bag.
///
/// The mark carries the "iCON" wordmark, so the word beside it is only what
/// follows — STORE, MARKETPLACE, REPAIR — set as part of the lockup rather than
/// as a word running on from the mark.
///
/// There is no account button: Account is on the bottom bar of both layouts.
class IconAppHeader extends StatelessWidget {
  final String title;
  final int cartCount;

  /// Shows an unread dot on the bell.
  final bool hasNotifications;

  final VoidCallback onNotifications;
  final VoidCallback onCart;

  const IconAppHeader({
    super.key,
    required this.title,
    required this.onNotifications,
    required this.onCart,
    this.hasNotifications = false,
    this.cartCount = 0,
  });

  /// The row's height at the text size in [context].
  static double heightOf(BuildContext context) =>
      AppMasthead.logoRow * chromeScale(context);

  @override
  Widget build(BuildContext context) {
    final mark = context.masthead.mark;

    return SizedBox(
      height: heightOf(context),
      child: Padding(
        // The bag's tap area runs into the gutter so that the bag itself, not
        // the empty square round it, lines up with everything below.
        padding: const EdgeInsets.only(
          left: AppSpacing.page,
          right: AppSpacing.page - (AppSize.minTap - AppSize.iconLg) / 2,
        ),
        child: Row(
          children: [
            Image.asset(
              'assets/branding/icon_logo.png',
              height: AppSize.logoMasthead,
              filterQuality: FilterQuality.high,
              color: mark,
              semanticLabel: 'iCON',
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              // Read as the word, not as five letters: some screen readers
              // spell an all-caps string out.
              child: Semantics(
                header: true,
                label: title,
                excludeSemantics: true,
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: AppMasthead.maxTextScale,
                  child: Text(
                    title.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    // Set in the same ink as the mark and separated by
                    // tracking alone, so "iCON STORE" is one lockup and not a
                    // mark with a competing title beside it.
                    style: context.text.serviceWord.copyWith(color: mark),
                  ),
                ),
              ),
            ),
            MotionGlyphButton(
              motion: GlyphMotion.bell,
              color: mark,
              semanticLabel: hasNotifications
                  ? 'Notifications, new'
                  : 'Notifications',
              dot: hasNotifications,
              onPressed: onNotifications,
            ),
            MotionGlyphButton(
              motion: GlyphMotion.bag,
              color: mark,
              semanticLabel: switch (cartCount) {
                0 => 'Bag, empty',
                1 => 'Bag, 1 item',
                _ => 'Bag, $cartCount items',
              },
              count: cartCount,
              onPressed: onCart,
            ),
          ],
        ),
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
