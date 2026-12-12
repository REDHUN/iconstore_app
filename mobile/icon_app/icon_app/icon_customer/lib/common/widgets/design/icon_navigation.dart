import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/colors/app_colors.dart';

import '../../../core/design.dart';
import '../../../core/motion.dart';
import '../common.dart' show AppHaptics;
import 'icon_primitives.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Navigation chrome: the service switcher, the app header, the search bar and
/// the bottom bar. All presentational — the owning screen supplies the state
/// and the callbacks.
/// ─────────────────────────────────────────────────────────────────────────────

/// The three service modes the app is organised around.
enum IconService {
  store('Store', Icons.storefront_outlined, Icons.storefront_rounded),
  marketplace('Marketplace', Icons.sell_outlined, Icons.sell_rounded),
  repair('Repair', Icons.build_outlined, Icons.build_rounded);

  const IconService(this.label, this.icon, this.activeIcon);

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// Compact segmented control: Store | Marketplace | Repair.
///
/// One pill slides between the three tabs rather than three pills fading in
/// and out, so the switch reads as a single control and the eye follows the
/// movement. 48 dp tall including its own 4 dp track inset.
class IconServiceSwitcher extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int> onSelect;

  const IconServiceSwitcher({
    super.key,
    required this.activeIndex,
    required this.onSelect,
  });

  /// The control's total height, exposed so a sliver header can size itself.
  static const height = 48.0;

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    const services = IconService.values;
    final active = activeIndex.clamp(0, services.length - 1);

    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: d.fill,
        borderRadius: BorderRadius.circular(IconRadius.md),
        border: Border.all(color: d.border),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          // Each tab is as wide as its own content needs — icon, gap, label and
          // a full IconSpace.md of breathing room on either side — and whatever
          // width is left over is shared out equally. Equal thirds squeezed
          // 'Marketplace' until it had to be scaled down while 'Store' sat
          // flush against its pill; proportional slots let every label render
          // at its true size with the same padding around it.
          final widths = _slotWidths(services, box.maxWidth);
          final offsets = <double>[0];
          for (final w in widths) {
            offsets.add(offsets.last + w);
          }
          return Stack(
            children: [
              AnimatedPositioned(
                duration: motionOf(context, Motion.micro),
                curve: Motion.move,
                left: offsets[active],
                top: 0,
                bottom: 0,
                width: widths[active],
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: d.primary,
                    borderRadius: BorderRadius.circular(IconRadius.sm),
                  ),
                ),
              ),
              Positioned.fill(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < services.length; i++)
                      SizedBox(
                        width: widths[i],
                        child: _ServiceTab(
                          service: services[i],
                          selected: i == active,
                          onTap: () {
                            if (i != active) AppHaptics.tap();
                            onSelect(i);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Width of each tab: its natural content width, plus an equal share of
  /// whatever space is left. If the labels cannot all fit, every tab shrinks by
  /// the same proportion so the padding stays even rather than collapsing on
  /// the longest name first.
  static List<double> _slotWidths(
    List<IconService> services,
    double available,
  ) {
    final natural = [for (final s in services) _ServiceTab.naturalWidth(s)];
    final total = natural.fold<double>(0, (a, b) => a + b);
    if (total >= available) {
      final scale = available / total;
      return [for (final w in natural) w * scale];
    }
    final extra = (available - total) / services.length;
    return [for (final w in natural) w + extra];
  }
}

class _ServiceTab extends StatelessWidget {
  final IconService service;
  final bool selected;
  final VoidCallback onTap;

  const _ServiceTab({
    required this.service,
    required this.selected,
    required this.onTap,
  });

  /// Padding either side of the tab's content. The label never sits closer than
  /// this to the pill's edge.
  static const _hPadding = IconSpace.md;
  static const _iconSize = 17.0;
  static const _gap = IconSpace.xs + 2;
  static const _fontSize = 13.0;

  /// The width this tab wants: padding, icon, gap and the label measured at its
  /// heaviest (selected) weight, so the tab does not resize when it is picked.
  static double naturalWidth(IconService service) {
    final painter = TextPainter(
      text: TextSpan(
        text: service.label,
        style: IconType.label.copyWith(
          fontSize: _fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    return _hPadding * 2 + _iconSize + _gap + painter.width;
  }

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    return Material(
      color: AppColors.transparent,
      borderRadius: BorderRadius.circular(IconRadius.sm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.expand(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _hPadding),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AnimatedSwitcher(
                  duration: motionOf(context, Motion.micro),
                  transitionBuilder: (child, a) =>
                      ScaleTransition(scale: a, child: child),
                  child: Icon(
                    // Outline when idle, filled when chosen: the selected tab is
                    // the only one that needs to shout. Icon and label share one
                    // colour per state — a lime glyph beside a white word read as
                    // a stray sticker rather than as one tab.
                    selected ? service.activeIcon : service.icon,
                    key: ValueKey(selected),
                    size: _iconSize,
                    color: selected ? d.onPrimary : d.textSecondary,
                  ),
                ),
                const SizedBox(width: _gap),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AnimatedDefaultTextStyle(
                      duration: motionOf(context, Motion.micro),
                      curve: Motion.enter,
                      style: IconType.label.copyWith(
                        fontSize: _fontSize,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        // Not a literal white: in dark mode the selected pill is
                        // lime, and white on lime is unreadable.
                        color: selected ? d.onPrimary : d.textSecondary,
                      ),
                      child: Text(service.label, maxLines: 1),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The compact app header: mark, title, and the notification / cart / profile
/// actions.
///
/// 44 dp of content with no boxed icon containers, which is roughly half what
/// the previous header cost, and the actions keep a 40 dp touch target.
class IconAppHeader extends StatelessWidget {
  final String title;
  final IconData markIcon;

  final int notificationCount;
  final int cartCount;

  final VoidCallback? onNotifications;
  final VoidCallback? onCart;
  final VoidCallback? onProfile;

  const IconAppHeader({
    super.key,
    required this.title,
    this.markIcon = Icons.storefront_rounded,
    this.notificationCount = 0,
    this.cartCount = 0,
    this.onNotifications,
    this.onCart,
    this.onProfile,
  });

  /// The header's content height, exposed so a sliver can size itself.
  static const height = 44.0;

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final label = title.startsWith('iCON ') ? title.substring(5).trim() : title;
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/branding/icon_logo.png',
                  height: 22,
                  filterQuality: FilterQuality.high,
                  color: d.textPrimary,
                  semanticLabel: 'iCON',
                ),
                if (label.isNotEmpty) ...[
                  const SizedBox(width: 7),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: IconType.page.copyWith(
                          fontSize: 18.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          height: 1.0,
                          color: d.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onNotifications != null)
            IconActionButton(
              Icons.notifications_none_rounded,
              tooltip: 'Notifications',
              badge: notificationCount,
              onTap: onNotifications,
            ),
          if (onCart != null)
            IconActionButton(
              Icons.shopping_cart_outlined,
              tooltip: 'Cart',
              badge: cartCount,
              onTap: onCart,
            ),
          if (onProfile != null)
            IconActionButton(
              Icons.person_outline_rounded,
              tooltip: 'Account',
              onTap: onProfile,
            ),
        ],
      ),
    );
  }
}

/// The search bar: 48 dp, white, hairline border, search glyph, filter button.
///
/// When [readOnly] it is a button that opens the search screen; the hint then
/// cycles through [suggestions] so the bar advertises what can be searched
/// without the user having to tap it first.
class IconSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final VoidCallback? onFilter;
  final int filterCount;
  final bool readOnly;
  final bool autofocus;

  /// Rotated through in the hint, one at a time. A single entry, or
  /// [readOnly] being false, keeps the hint still.
  final List<String> suggestions;

  const IconSearchBar({
    super.key,
    this.controller,
    this.onSubmitted,
    this.onChanged,
    this.onTap,
    this.onFilter,
    this.filterCount = 0,
    this.readOnly = false,
    this.autofocus = false,
    this.suggestions = const ['Search iPhone, Galaxy, OnePlus...'],
  });

  /// The bar's height, exposed so a sliver header can size itself.
  static const height = 48.0;

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final hasFilter = onFilter != null;
    return Container(
      height: height,
      padding: EdgeInsets.only(left: 14, right: hasFilter ? 4 : 14),
      decoration: BoxDecoration(
        color: d.card,
        borderRadius: BorderRadius.circular(IconRadius.lg),
        border: Border.all(color: d.border),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: IconSize.icon, color: d.primary),
          const SizedBox(width: IconSpace.sm + 2),
          Expanded(
            child: readOnly
                ? _AnimatedSearchHint(suggestions: suggestions, onTap: onTap)
                : TextField(
                    controller: controller,
                    autofocus: autofocus,
                    textInputAction: TextInputAction.search,
                    onSubmitted: onSubmitted,
                    onChanged: onChanged,
                    onTap: onTap,
                    style: IconType.body.copyWith(fontSize: 14.5),
                    cursorColor: d.primary,
                    decoration: InputDecoration(
                      isDense: true,
                      filled: false,
                      hintText: suggestions.isEmpty
                          ? 'Search'
                          : suggestions.first,
                      hintStyle: IconType.body.copyWith(
                        fontSize: 14.5,
                        color: d.textSecondary,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
          ),
          if (hasFilter) ...[
            const SizedBox(width: IconSpace.sm),
            Stack(
              clipBehavior: Clip.none,
              children: [
                Material(
                  color: AppColors.transparent,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      AppHaptics.light();
                      onFilter!();
                    },
                    child: SizedBox(
                      width: IconSize.iconButton,
                      height: IconSize.iconButton,
                      child: Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: d.primary,
                      ),
                    ),
                  ),
                ),
                if (filterCount > 0)
                  Positioned(
                    top: 2,
                    right: 2,
                    child: IgnorePointer(
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 16),
                        height: 16,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: d.primary,
                          borderRadius: BorderRadius.circular(IconRadius.pill),
                          border: Border.all(color: d.card, width: 1.5),
                        ),
                        child: Text(
                          filterCount > 99 ? '99+' : '$filterCount',
                          style: IconType.badge.copyWith(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The rotating hint inside a read-only [IconSearchBar].
///
/// Each phrase slides up and out while the next slides up and in. It stops
/// entirely under reduced motion, where it shows the first phrase and nothing
/// moves.
class _AnimatedSearchHint extends StatefulWidget {
  final List<String> suggestions;
  final VoidCallback? onTap;
  const _AnimatedSearchHint({required this.suggestions, this.onTap});

  @override
  State<_AnimatedSearchHint> createState() => _AnimatedSearchHintState();
}

class _AnimatedSearchHintState extends State<_AnimatedSearchHint> {
  static const _hold = Duration(milliseconds: 2600);

  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.suggestions.length > 1) {
      _timer = Timer.periodic(_hold, (_) {
        if (mounted) {
          setState(() => _index = (_index + 1) % widget.suggestions.length);
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final still = reducedMotion(context) || widget.suggestions.length < 2;
    final text = Text(
      widget.suggestions.isEmpty
          ? 'Search'
          : widget.suggestions[still ? 0 : _index],
      key: ValueKey(still ? 0 : _index),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: IconType.body.copyWith(fontSize: 14.5, color: d.textSecondary),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      // No fixed height: at a large text scale a 20dp box sliced the
      // descenders off the hint. The line sizes itself instead.
      child: Align(
        alignment: Alignment.centerLeft,
        child: still
            ? text
            : AnimatedSwitcher(
                duration: const Duration(milliseconds: 420),
                // One phrase leaves before the next arrives. Fading both
                // over the same window left two legible labels stacked in
                // the search field for a third of a second in every cycle,
                // on the busiest control of the home screen. The interval
                // holds the incoming phrase at zero opacity until the
                // outgoing one has gone -- the switcher drives the outgoing
                // child with the same animation in reverse, so one curve
                // sequences both halves.
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim.drive(
                    CurveTween(curve: const Interval(0.55, 1.0)),
                  ),
                  child: child,
                ),
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.centerLeft,
                  children: [...previous, ?current],
                ),
                child: text,
              ),
      ),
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

/// The floating pill bottom bar: pure white, soft shadow, dark green pill when active.
///
/// Floats above the system gesture inset so it never sits under the Android
/// navigation bar or the iOS home indicator.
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

  static const barHeight = 56.0;
  static const bottomGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 4, 12, bottomInset + bottomGap),
      child: Container(
        height: barHeight,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: d.card,
          borderRadius: BorderRadius.circular(IconRadius.pill),
          border: Border.all(color: d.border.withValues(alpha: 0.7)),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              if (i == currentIndex)
                _NavTab(
                  item: items[i],
                  selected: true,
                  onTap: () => onSelect(i),
                )
              else
                Expanded(
                  child: _NavTab(
                    item: items[i],
                    selected: false,
                    onTap: () {
                      AppHaptics.tap();
                      onSelect(i);
                    },
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final IconNavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavTab({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    // The chosen destination is a filled pill carrying its own name; the rest
    // are glyphs. One label on the bar at a time keeps the row quiet and makes
    // where-you-are readable at a glance rather than by colour alone. The name
    // is still on every tab for a screen reader, via [Semantics] below.
    final color = selected ? d.onPrimary : d.textSecondary;
    final icon = Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(
          selected ? item.activeIcon : item.icon,
          size: selected ? 20 : 23,
          color: color,
        ),
        if (item.badge > 0)
          Positioned(
            top: -3,
            right: -7,
            child: Container(
              constraints: const BoxConstraints(minWidth: 16),
              height: 16,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? IconPalette.accent : d.primary,
                borderRadius: BorderRadius.circular(IconRadius.pill),
                border: Border.all(
                  color: selected ? d.primary : d.card,
                  width: 1.5,
                ),
              ),
              child: Text(
                item.badge > 99 ? '99+' : '${item.badge}',
                style: IconType.badge.copyWith(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? IconPalette.onAccent : AppColors.white,
                ),
              ),
            ),
          ),
      ],
    );

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      value: item.badge > 0 ? '${item.badge}' : null,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: motionOf(context, Motion.micro),
            curve: Motion.enter,
            height: 44,
            padding: EdgeInsets.symmetric(horizontal: selected ? 14 : 6),
            decoration: ShapeDecoration(
              color: selected ? d.primary : AppColors.transparent,
              shape: const StadiumBorder(),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  // The label animates its own width away rather than vanishing,
                  // so the pill grows and shrinks instead of popping.
                  ClipRect(
                    child: AnimatedAlign(
                      duration: motionOf(context, Motion.micro),
                      curve: Motion.enter,
                      alignment: Alignment.centerLeft,
                      widthFactor: selected ? 1 : 0,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 7),
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: IconType.label.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: d.onPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
