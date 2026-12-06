import 'package:flutter/material.dart';

import '../../../core/colors/app_colors.dart';

import '../../../core/design.dart';
import '../../../core/motion.dart';
import '../common.dart' show AppHaptics;

/// ─────────────────────────────────────────────────────────────────────────────
/// Small shared pieces the bigger iCON components are assembled from.
/// Everything here is presentational: no API calls, no navigation.
/// ─────────────────────────────────────────────────────────────────────────────

/// A white card with the hairline border the design system uses everywhere.
///
/// This is the one place card geometry is defined: a change to the radius or
/// the border lands on every card in the app at once.
class IconCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color? color;
  final Color? borderColor;

  /// Press-scale feedback. On for tappable cards, off for static ones.
  final bool bouncy;

  const IconCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.radius = IconRadius.xl,
    this.color,
    this.borderColor,
    this.bouncy = true,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor ?? d.border),
    );
    Widget card = Material(
      color: color ?? d.card,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding ?? EdgeInsets.zero, child: child)
          : InkWell(
              onTap: () {
                AppHaptics.tap();
                onTap!();
              },
              child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
            ),
    );
    if (bouncy && onTap != null) card = IconPressable(child: card);
    return card;
  }
}

/// Scales its child down a touch while a finger is on it.
///
/// Distinct from a ripple: the ripple says *where*, the scale says *this whole
/// thing is one control*. 110 ms, which is below the 150 ms floor on purpose —
/// press feedback has to feel like a consequence, not an animation.
class IconPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const IconPressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.975,
  });

  @override
  State<IconPressable> createState() => _IconPressableState();
}

class _IconPressableState extends State<IconPressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final child = AnimatedScale(
      scale: _down ? widget.scale : 1,
      duration: motionOf(context, Motion.feedback),
      curve: Motion.springy,
      child: widget.child,
    );
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: widget.onTap == null
          ? child
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                AppHaptics.tap();
                widget.onTap!();
              },
              child: child,
            ),
    );
  }
}

/// A compact pill: discount percentages, condition grades, "Free delivery".
class IconBadge extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? background;
  final Color? foreground;

  /// A hairline instead of a fill, for badges that sit on a photo.
  final bool outlined;

  const IconBadge(
    this.label, {
    super.key,
    this.icon,
    this.background,
    this.foreground,
    this.outlined = false,
  });

  /// Dark green with white text. The default emphasis.
  const IconBadge.primary(this.label, {super.key, this.icon})
    : background = IconPalette.primary,
      foreground = IconPalette.onPrimary,
      outlined = false;

  /// Lime with dark green text. For savings, which should catch the eye.
  const IconBadge.accent(this.label, {super.key, this.icon})
    : background = IconPalette.accent,
      foreground = IconPalette.onAccent,
      outlined = false;

  const IconBadge.success(this.label, {super.key, this.icon})
    : background = IconPalette.successSoft,
      foreground = IconPalette.success,
      outlined = false;

  @override
  Widget build(BuildContext context) {
    final bg = background ?? IconPalette.fill;
    final fg = foreground ?? IconPalette.textPrimary;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: icon == null ? 7 : 8,
        vertical: 3.5,
      ),
      decoration: BoxDecoration(
        color: outlined ? AppColors.transparent : bg,
        borderRadius: BorderRadius.circular(IconRadius.sm),
        border: outlined ? Border.all(color: fg.withValues(alpha: 0.4)) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: IconType.badge.copyWith(color: fg),
          ),
        ],
      ),
    );
  }
}

/// A 40 dp square icon button for the header: hairline border, no fill.
///
/// Replaces the heavier bordered containers the old header used. The badge is
/// drawn outside the border so a two-digit count never clips.
class IconActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final int badge;
  final bool dot;

  /// Drawn on the dark green brand surface rather than on white.
  final bool onDark;

  const IconActionButton(
    this.icon, {
    super.key,
    this.onTap,
    this.tooltip = '',
    this.badge = 0,
    this.dot = false,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final fg = onDark ? AppColors.white : d.primary;
    final button = Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: AppColors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap == null
                ? null
                : () {
                    AppHaptics.light();
                    onTap!();
                  },
            // The circle itself is transparent — only the icon is painted — so
            // sizing the tap area to 48 rather than IconSize.iconButton (40)
            // changes nothing on screen but the ripple's diameter, and gets
            // the back, cart and delete buttons up to Android's minimum.
            child: SizedBox(
              width: IconSize.minTap,
              height: IconSize.minTap,
              child: Center(
                child: Container(
                  width: IconSize.iconButton,
                  height: IconSize.iconButton,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: onDark
                          ? AppColors.white.withValues(alpha: 0.28)
                          : d.border,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 20, color: fg),
                ),
              ),
            ),
          ),
        ),
        // Badge and dot are inset by half the difference between the tap area
        // and the old 40 box, so they sit against the icon exactly as before
        // rather than drifting out to the larger corner.
        if (badge > 0)
          Positioned(
            top: (IconSize.minTap - IconSize.iconButton) / 2,
            right: (IconSize.minTap - IconSize.iconButton) / 2,
            child: IgnorePointer(
              child: AnimatedSwitcher(
                duration: motionOf(context, Motion.micro),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Container(
                  key: ValueKey(badge),
                  constraints: const BoxConstraints(minWidth: 17),
                  height: 17,
                  padding: const EdgeInsets.symmetric(horizontal: 4.5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: onDark ? IconPalette.accent : d.primary,
                    borderRadius: BorderRadius.circular(IconRadius.pill),
                    border: Border.all(
                      color: onDark ? IconPalette.primary : AppColors.white,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    badge > 99 ? '99+' : '$badge',
                    style: IconType.badge.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: onDark ? IconPalette.primary : AppColors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (dot && badge == 0)
          Positioned(
            top: 8 + (IconSize.minTap - IconSize.iconButton) / 2,
            right: 8 + (IconSize.minTap - IconSize.iconButton) / 2,
            child: IgnorePointer(
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: IconPalette.error,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: onDark ? IconPalette.primary : AppColors.white,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    // The icon carries no text, so [tooltip] is also the only thing a screen
    // reader has to go on. A badge is state, not a name, so it is announced as
    // a value alongside the label rather than being left to the bare glyph.
    return Semantics(
      button: true,
      label: tooltip.isEmpty ? null : tooltip,
      value: badge > 0 ? '$badge' : null,
      child: tooltip.isEmpty
          ? button
          : Tooltip(message: tooltip, child: button),
    );
  }
}

/// A section heading: title on the left, an optional count and "See all".
class IconSectionHeader extends StatelessWidget {
  final String title;

  /// A quiet count or qualifier next to the title ("128 phones").
  final String? trailing;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry? padding;

  const IconSectionHeader(
    this.title, {
    super.key,
    this.trailing,
    this.actionLabel,
    this.onAction,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final showAction = actionLabel != null && onAction != null;
    return Padding(
      padding:
          padding ??
          EdgeInsets.fromLTRB(
            IconSpace.screen,
            0,
            showAction ? IconSpace.sm : IconSpace.screen,
            0,
          ),
      child: Row(
        children: [
          // The title, the count and the gap before the action used to be
          // three flex-1 children of one Row, so the title was capped at a
          // third of the width however short the count was: "Best deals
          // today" rendered as "Best deals t..." on an ordinary phone, and
          // "Shop by category" lost its last word at a 1.3x text scale.
          //
          // One tight Expanded now owns the whole left side. Inside it the
          // count takes its intrinsic width and the title takes everything
          // that is left, so the title only ellipsises under real pressure.
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: IconType.section,
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: IconSpace.sm),
                  Text(
                    trailing!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: IconType.caption,
                  ),
                ],
              ],
            ),
          ),
          if (showAction)
            TextButton(
              onPressed: () {
                AppHaptics.tap();
                onAction!();
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: IconSpace.sm),
                minimumSize: const Size(0, 34),
                // Painted 34 high to sit level with the heading beside it, but
                // left on Material's default padded tap target so the finger
                // still gets 48dp. shrinkWrap here would hand back a 34px
                // target on what is the only action in many section headers.
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: IconType.button.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(Icons.arrow_forward_rounded, size: 14),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The neutral panel a product photo sits on.
///
/// `BoxFit.contain` and a fixed panel height together are what stop catalogue
/// images from being stretched or cropped: the panel is the constant, the
/// photo fits inside it.
class IconImagePanel extends StatelessWidget {
  final Widget child;
  final double? height;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? color;

  const IconImagePanel({
    super.key,
    required this.child,
    this.height,
    this.radius = IconRadius.md,
    this.padding = const EdgeInsets.all(IconSpace.sm),
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: color ?? IconDesign.of(context).imageBackground,
        borderRadius: BorderRadius.circular(radius),
      ),
      padding: padding,
      child: child,
    );
  }
}

/// The tone of an [IconNotice], which decides its colour and its icon.
enum IconNoticeTone {
  /// Neutral: a fact the user should read but need not act on.
  info,

  /// Something is unavailable or will need attention soon.
  warning,

  /// Something failed, or blocks what the user was about to do.
  error,

  /// Something is confirmed or included.
  success,
}

/// A quiet inline notice: one icon, one line or two of text, no action.
///
/// This exists because the same small bordered box kept being hand-rolled —
/// "this combination is sold out", "pay on delivery is unavailable here" —
/// each time with its own radius, padding and grey. One component means a
/// notice reads the same wherever it appears, and picks up dark mode for free.
///
/// It is deliberately not a banner and deliberately has no button: an inline
/// notice explains the state of the thing next to it. When the user has to
/// *do* something, that belongs in a real action, not in a tinted box.
class IconNotice extends StatelessWidget {
  final String message;
  final IconNoticeTone tone;

  /// Overrides the tone's default glyph.
  final IconData? icon;

  const IconNotice(
    this.message, {
    super.key,
    this.tone = IconNoticeTone.info,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);

    // Info is the only tone drawn on the card surface rather than a tint: a
    // neutral fact should not look like a status.
    final (Color bg, Color border, Color fg, IconData glyph) = switch (tone) {
      IconNoticeTone.info => (
        d.fill,
        d.border,
        d.textSecondary,
        Icons.info_outline_rounded,
      ),
      IconNoticeTone.warning => (
        IconPalette.warningSoft,
        IconPalette.warningSoft,
        IconPalette.warning,
        Icons.schedule_rounded,
      ),
      IconNoticeTone.error => (
        IconPalette.errorSoft,
        IconPalette.errorSoft,
        IconPalette.error,
        Icons.error_outline_rounded,
      ),
      IconNoticeTone.success => (
        IconPalette.successSoft,
        IconPalette.successSoft,
        IconPalette.success,
        Icons.check_circle_outline_rounded,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: IconSpace.md,
        vertical: IconSpace.md,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(IconRadius.md),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? glyph, size: IconSize.iconSm + 2, color: fg),
          const SizedBox(width: IconSpace.sm),
          Expanded(
            child: Text(
              message,
              style: IconType.caption.copyWith(fontSize: 13, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
