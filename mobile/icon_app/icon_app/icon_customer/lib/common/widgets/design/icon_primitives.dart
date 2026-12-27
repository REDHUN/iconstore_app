import 'package:flutter/material.dart';

import '../../../core/design.dart';
import '../../../core/motion.dart';
import '../../../theme/theme.dart';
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

/// A small square control painted at one size and tapped at another.
///
/// The add-to-cart button on a product card and the filter glyph inside a 48dp
/// search bar are drawn small on purpose — the layout around them is tight —
/// but a 40dp target is under both platforms' floor. This lays the control out
/// at [minTap] and centres the painted [child] inside it, so the finger gets
/// the whole box while the button still *looks* like [size].
///
/// Flutter will not hit-test a position outside a render box, so the touch
/// area genuinely has to be the layout size: an [OverflowBox] grows the paint
/// and nothing else. Where the extra space cannot be spared, pass a smaller
/// [minTap] rather than pretending.
///
/// Use it for a bare [InkWell] or [GestureDetector]. Material's own buttons
/// already pad themselves to 48 and need none of this.
class IconMinTapTarget extends StatelessWidget {
  /// What the control paints.
  final double size;

  /// What it occupies, and therefore what accepts a tap. Defaults to
  /// [IconSize.minTap], which clears Android's 48dp and iOS's 44pt at once.
  final double minTap;

  final VoidCallback? onTap;

  /// Shapes the ripple. Square controls want their own corner radius so the
  /// ink does not spill far past the painted button's corners.
  final BorderRadius? borderRadius;

  final String? tooltip;

  /// The painted control, centred inside the touch area.
  final Widget child;

  const IconMinTapTarget({
    super.key,
    required this.size,
    required this.child,
    this.onTap,
    this.minTap = IconSize.minTap,
    this.borderRadius,
    this.tooltip,
  });

  /// The side of the box this control occupies.
  double get extent => size > minTap ? size : minTap;

  @override
  Widget build(BuildContext context) {
    final shape = borderRadius == null
        ? const CircleBorder()
        : RoundedRectangleBorder(borderRadius: borderRadius!);

    Widget response = Material(
      color: AppPalette.transparent,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: SizedBox(
          width: extent,
          height: extent,
          child: Center(child: child),
        ),
      ),
    );
    if (tooltip != null && tooltip!.isNotEmpty) {
      response = Tooltip(message: tooltip!, child: response);
    }
    return response;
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

/// What an [IconBadge] says, where it does not name its colours.
enum _BadgeTone { neutral, primary, accent, success }

/// A compact pill: discount percentages, condition grades, "Free delivery".
class IconBadge extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? background;
  final Color? foreground;

  /// A hairline instead of a fill, for badges that sit on a photo.
  final bool outlined;

  final _BadgeTone _tone;

  const IconBadge(
    this.label, {
    super.key,
    this.icon,
    this.background,
    this.foreground,
    this.outlined = false,
  }) : _tone = _BadgeTone.neutral;

  /// The main colour, with words that stand on it. The default emphasis.
  const IconBadge.primary(this.label, {super.key, this.icon})
    : background = null,
      foreground = null,
      _tone = _BadgeTone.primary,
      outlined = false;

  /// The accent. For savings, which should catch the eye.
  const IconBadge.accent(this.label, {super.key, this.icon})
    : background = null,
      foreground = null,
      _tone = _BadgeTone.accent,
      outlined = false;

  const IconBadge.success(this.label, {super.key, this.icon})
    : background = null,
      foreground = null,
      _tone = _BadgeTone.success,
      outlined = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (ground, words) = switch (_tone) {
      _BadgeTone.neutral => (colors.surfaceMuted, colors.textPrimary),
      _BadgeTone.primary => (colors.actionPrimary, colors.onActionPrimary),
      _BadgeTone.accent => (colors.accent, colors.wordsOn(colors.accent)),
      _BadgeTone.success => (colors.successWash, colors.success),
    };
    final bg = background ?? ground;
    final fg = foreground ?? words;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: icon == null ? 9 : 9,
        vertical: 4.5,
      ),
      decoration: BoxDecoration(
        color: outlined ? AppPalette.transparent : bg,
        borderRadius: BorderRadius.circular(IconRadius.pill),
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
            style: IconType.badge.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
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
    final fg = onDark ? context.colors.surface : context.colors.mainInk;
    final button = Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: AppPalette.transparent,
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
                          ? context.colors.surface.withValues(alpha: 0.28)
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
                    color: onDark ? context.colors.accent : d.primary,
                    borderRadius: BorderRadius.circular(IconRadius.pill),
                    border: Border.all(
                      color: onDark
                          ? context.colors.mainInk
                          : context.colors.surface,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    badge > 99 ? '99+' : '$badge',
                    style: IconType.badge.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: onDark
                          ? context.colors.mainInk
                          : context.colors.onActionPrimary,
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
                  color: context.colors.danger,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: onDark
                        ? context.colors.mainInk
                        : context.colors.surface,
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.iconType.section,
                ),
                if (trailing != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    trailing!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.iconType.caption,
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
                foregroundColor: IconDesign.of(context).textPrimary,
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
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 3),
                  const Icon(Icons.arrow_forward_rounded, size: 13),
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
        context.colors.warningWash,
        context.colors.warningWash,
        context.colors.warning,
        Icons.schedule_rounded,
      ),
      IconNoticeTone.error => (
        context.colors.dangerWash,
        context.colors.dangerWash,
        context.colors.danger,
        Icons.error_outline_rounded,
      ),
      IconNoticeTone.success => (
        context.colors.successWash,
        context.colors.successWash,
        context.colors.success,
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
              style: context.iconType.caption.copyWith(fontSize: 13, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
