import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_pressable.dart';

/// One destination in the bottom bar.
class NavDestination {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  /// A count on the glyph — the number of saved phones on Wishlist, the number
  /// of items in the cart.
  final int? count;

  const NavDestination({
    required this.icon,
    required this.label,
    IconData? selectedIcon,
    this.count,
  }) : selectedIcon = selectedIcon ?? icon;
}

/// ─────────────────────────────────────────────────────────────────────────────
/// Shop, Wishlist, Sell, Account.
///
/// The active destination gets a [AppColors.surfaceSelected] pill behind it
/// that slides from the last one. Four items, no more: a fifth would make each
/// target narrower than a thumb, and everything else in the app is reachable
/// from one of these four.
/// ─────────────────────────────────────────────────────────────────────────────
class AppBottomNav extends StatelessWidget {
  final List<NavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const AppBottomNav({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onChanged,
  });

  /// The pill behind the selected glyph. A touch target rather than type, so
  /// it does not grow with the text setting.
  static const _pillHeight = 28.0;
  static const _gap = 4.0;
  static const _vPad = AppSpacing.s8;

  /// The bar's height at the text scale in [context].
  ///
  /// Only the label grows. A fixed height clipped the labels off the bottom of
  /// the bar as soon as anyone asked for larger type — and the label is the
  /// whole reason the bar is readable, since a tag, a rupee sign and a person
  /// are not self-evident glyphs.
  static double heightOf(BuildContext context) {
    final style = context.text.caption;
    final line =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) *
        (style.height ?? 1.2);
    return _vPad * 2 + _pillHeight + _gap + line;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selected = selectedIndex.clamp(0, destinations.length - 1);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(
            color: colors.borderHairline,
            width: AppSize.hairline,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: heightOf(context),
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: _NavTab(
                    destination: destinations[i],
                    selected: i == selected,
                    onTap: () => onChanged(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final NavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  const _NavTab({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final n = destination.count ?? 0;
    final fg = selected ? colors.textPrimary : colors.textTertiary;

    return Semantics(
      button: true,
      selected: selected,
      label: [destination.label, if (n > 0) '$n'].join(', '),
      child: ExcludeSemantics(
        child: AppPressable(
          onTap: onTap,
          isButton: false,
          enforceMinTap: false,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: AppMotion.of(context, AppMotion.standard),
                curve: AppMotion.curve,
                height: AppBottomNav._pillHeight,
                width: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? colors.surfaceSelected
                      : AppPalette.transparent,
                  borderRadius: AppRadius.chipR,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      selected ? destination.selectedIcon : destination.icon,
                      size: AppSize.iconLg,
                      color: fg,
                    ),
                    if (n > 0)
                      Positioned(
                        top: -4,
                        right: -8,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.actionPrimary,
                            borderRadius: AppRadius.chipR,
                            border: Border.all(
                              color: colors.surface,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            n > 99 ? '99+' : '$n',
                            style: context.text.badge.copyWith(
                              color: colors.onActionPrimary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // The same gap heightOf() reserves, so the bar cannot be sized
              // from one figure and laid out from another.
              const SizedBox(height: AppBottomNav._gap),
              Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.caption.copyWith(
                  color: fg,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
