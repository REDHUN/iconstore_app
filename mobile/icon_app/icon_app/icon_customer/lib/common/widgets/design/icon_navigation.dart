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

/// How much taller the header's chrome is than its design size.
///
/// One figure for the switcher, the search bar and the collapsing header that
/// reserves room for both: measured off the same 14.5sp body size and capped
/// at 1.6x, so the three can never disagree about how tall the header is and
/// leave the sliver a pixel short. Past 1.6x an ever-taller header costs more
/// of the page than it returns.
double chromeScale(BuildContext context) =>
    (MediaQuery.textScalerOf(context).scale(14.5) / 14.5).clamp(1.0, 1.6);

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
/// movement.
///
/// The track is a white card with the same border and corner family as the
/// bottom bar, so the two ends of the screen read as one chrome rather than
/// as a tinted strip at the top and a floating card at the bottom. 48 dp tall
/// at normal text size, including its own 4 dp inset; see [heightOf].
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
  static const height = 48.0;

  /// The control's height at the current text scale.
  ///
  /// Capped at 1.6x, matching [IconSearchBar] and the collapsing header, so
  /// the three cannot disagree about how tall the header is.
  static double heightOf(BuildContext context) => height * scaleOf(context);

  /// The text scale the control lays itself out at, clamped.
  static double scaleOf(BuildContext context) => chromeScale(context);

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    const services = IconService.values;
    final active = activeIndex.clamp(0, services.length - 1);

    return Container(
      height: heightOf(context),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: d.card,
        borderRadius: BorderRadius.circular(IconRadius.xxl),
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
          final widths = _slotWidths(
            services,
            box.maxWidth,
            MediaQuery.textScalerOf(context),
          );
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
                    borderRadius: BorderRadius.circular(IconRadius.xl),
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
    TextScaler scaler,
  ) {
    final natural = [
      for (final s in services) _ServiceTab.naturalWidth(s, scaler),
    ];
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
  ///
  /// Measured through the ambient [TextScaler]. Measuring at 1.0 and then
  /// rendering scaled type is how a segmented control ends up with its longest
  /// label clipped the moment someone turns their text up.
  static double naturalWidth(IconService service, TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(
        text: service.label,
        style: IconType.label.copyWith(
          fontSize: _fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      textScaler: scaler,
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    return _hPadding * 2 + _iconSize + _gap + painter.width;
  }

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final limeOnPill = d.primary != d.accent;
    return Material(
      color: AppColors.transparent,
      borderRadius: BorderRadius.circular(IconRadius.xl),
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
                    // Outline when idle, filled when chosen: the selected tab
                    // is the only one that needs to shout. On the dark pill
                    // the glyph takes the brand lime and the word stays white,
                    // which is the pairing the brand already uses on the mark
                    // in the header. In dark mode the pill *is* the lime, so
                    // there the glyph goes back to the pill's own text colour.
                    selected ? service.activeIcon : service.icon,
                    key: ValueKey(selected),
                    size: _iconSize,
                    color: selected
                        ? (limeOnPill ? d.accent : d.onPrimary)
                        : d.textSecondary,
                  ),
                ),
                const SizedBox(width: _gap),
                Flexible(
                  child: AnimatedDefaultTextStyle(
                    duration: motionOf(context, Motion.micro),
                    curve: Motion.enter,
                    style: IconType.label.copyWith(
                      fontSize: _fontSize,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      // Not a literal white: in dark mode the selected pill is
                      // lime, and white on lime is unreadable.
                      color: selected ? d.onPrimary : d.textSecondary,
                    ),
                    // No FittedBox: the slots are measured at the live text
                    // scale, so a scaled label has room to be bigger instead
                    // of being shrunk back to 13sp.
                    child: Text(
                      service.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
    // The logo image carries the "iCON" wordmark, so the text beside it is
    // only what follows: "Store", set in caps to sit as part of the lockup
    // rather than as a word running on from the mark.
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
                          style: IconType.page.copyWith(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w700,
                            // Caps need air between the letters where the
                            // sentence-case setting wanted them pulled in.
                            letterSpacing: 0.6,
                            height: 1.0,
                            color: d.primary,
                          ),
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

  /// The bar's height at normal text size, exposed so a sliver header can size
  /// itself.
  static const height = 48.0;

  /// The bar's height at the text scale in [context].
  ///
  /// A fixed 48 sliced the hint's descenders off at a large text setting, and
  /// the filter glyph with it. The bar grows with the type it contains — and
  /// stops growing at 1.6x, past which an ever-taller search field costs more
  /// of the page than it returns.
  static double heightOf(BuildContext context) => height * chromeScale(context);

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final hasFilter = onFilter != null;
    return Container(
      height: heightOf(context),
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
                // A read-only bar is a button that opens the search screen.
                // Without this it is announced as whatever the hint happens to
                // say, which is placeholder copy, not a name.
                ? Semantics(
                    button: true,
                    label: 'Search phones',
                    hint: 'Opens search',
                    excludeSemantics: true,
                    child: _AnimatedSearchHint(
                      suggestions: suggestions,
                      onTap: onTap,
                    ),
                  )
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
                // Painted at 40 to sit inside the 48dp bar without crowding
                // the hint; the touch area is the full 48.
                Semantics(
                  button: true,
                  label: 'Filters',
                  value: filterCount > 0 ? '$filterCount' : null,
                  child: IconMinTapTarget(
                    size: IconSize.iconButton,
                    onTap: () {
                      AppHaptics.light();
                      onFilter!();
                    },
                    child: Icon(Icons.tune_rounded, size: 18, color: d.primary),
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    _arm();
  }

  /// (Re)starts the rotation, unless there is nothing to rotate, the user has
  /// asked for reduced motion, or the whole screen is offstage behind another
  /// tab — where a hint cycling in a search bar nobody can see is a rebuild
  /// every 2.6 seconds for nothing.
  void _arm() {
    _timer?.cancel();
    if (widget.suggestions.length < 2 ||
        !TickerMode.valuesOf(context).enabled ||
        reducedMotion(context)) {
      return;
    }
    _timer = Timer.periodic(_hold, (_) {
      if (mounted) {
        setState(() => _index = (_index + 1) % widget.suggestions.length);
      }
    });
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

/// The floating bottom bar: a white card, every destination named, and a lime
/// chip behind the glyph of the one you are on.
///
/// Every tab is the same width and carries its own label, always. The earlier
/// bar named only the selected tab and let its pill grow, so the four other
/// targets shifted sideways on every switch and a shopper had to recognise
/// four unlabelled glyphs — a tag, a spanner and a rupee sign are not
/// self-evident. Fixed slots mean a tab is always in the same place, which is
/// what makes a bottom bar fast.
///
/// The selected mark is the brand lime rather than a dark green fill: it is
/// lighter on a white bar, and it leaves the label in ordinary text colour so
/// weight and colour both say "here" instead of colour alone.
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

  /// The chip behind the selected glyph.
  static const chipHeight = 32.0;
  static const chipWidth = 46.0;

  static const _labelSize = 11.0;
  static const _labelLine = _labelSize * 1.25;
  static const _vPad = 7.0;
  static const _gap = 3.0;

  /// The bar at normal text size. [heightOf] is what it actually measures.
  static const barHeight = _vPad * 2 + chipHeight + _gap + _labelLine;

  static const bottomGap = 10.0;

  /// The bar's height at the current text scale.
  ///
  /// Only the label grows: the chip is a touch target, not type, and growing
  /// it with the text setting would push the bar over a third of a small
  /// screen. Capped at 1.6x for the same reason, which is where the label
  /// stops being the thing that limits the bar.
  static double heightOf(BuildContext context) {
    final scale =
        MediaQuery.textScalerOf(context).scale(_labelSize) / _labelSize;
    return barHeight + (scale.clamp(1.0, 1.6) - 1) * _labelLine;
  }

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 4, 12, bottomInset + bottomGap),
      child: Container(
        height: heightOf(context),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: _vPad),
        decoration: BoxDecoration(
          color: d.card,
          borderRadius: BorderRadius.circular(IconRadius.hero),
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
              Expanded(
                child: _NavTab(
                  item: items[i],
                  selected: i == currentIndex,
                  onTap: () {
                    if (i != currentIndex) AppHaptics.tap();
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
    final duration = motionOf(context, Motion.micro);
    // The glyph sits on the lime in both themes: in dark mode the brand
    // surface is the lime itself, so onAccent is the readable pair either way.
    final glyph = selected ? IconPalette.onAccent : d.textSecondary;

    final icon = Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(selected ? item.activeIcon : item.icon, size: 21, color: glyph),
        if (item.badge > 0)
          Positioned(
            top: -4,
            right: -8,
            child: Container(
              constraints: const BoxConstraints(minWidth: 16),
              height: 16,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: d.primary,
                borderRadius: BorderRadius.circular(IconRadius.pill),
                border: Border.all(
                  color: selected ? IconPalette.accent : d.card,
                  width: 1.5,
                ),
              ),
              child: Text(
                item.badge > 99 ? '99+' : '${item.badge}',
                style: IconType.badge.copyWith(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: d.onPrimary,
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
        borderRadius: BorderRadius.circular(IconRadius.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: duration,
              curve: Motion.enter,
              width: IconBottomNavigation.chipWidth,
              height: IconBottomNavigation.chipHeight,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? d.accent : AppColors.transparent,
                borderRadius: BorderRadius.circular(IconRadius.md),
              ),
              child: icon,
            ),
            const SizedBox(height: 3),
            // The label is on every tab, so the only thing that changes with
            // the selection is its weight and colour. Scaled type gets the
            // room the bar reserved for it, and is cut rather than wrapped:
            // a two-line label would change the bar's height per tab.
            Flexible(
              child: AnimatedDefaultTextStyle(
                duration: duration,
                curve: Motion.enter,
                style: IconType.label.copyWith(
                  fontSize: 11,
                  height: 1.25,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? d.textPrimary : d.textSecondary,
                ),
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
