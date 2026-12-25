import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_pressable.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// A variant row: a radio, a title, a sub-label, and a price on the right.
///
/// The exchange flow's storage step and the product page's variant list are the
/// same row — "128 GB · Most popular · ₹28,400" — so they are one widget. The
/// price is right-aligned because a column of prices is read down, not across,
/// and a shopper comparing 128 against 256 is comparing the two numbers at the
/// end of the line.
///
/// The whole row is the tap target, not the radio: a 20 px circle is a
/// needlessly hard thing to hit when the row beside it means the same.
/// ─────────────────────────────────────────────────────────────────────────────
class RadioCard extends StatelessWidget {
  final String title;

  /// A quieter line under the title: "Most popular", "Settings › General ›
  /// About", "Out of stock".
  final String? subtitle;

  /// Right-aligned, usually a price or a delta: "₹28,400", "+₹1,800".
  final String? trailing;

  /// A second, quieter line under [trailing].
  final String? trailingNote;

  /// A quieter line *above* [trailing]: "Get up to", "From". It reads as the
  /// preposition the price needs, which is why it goes above rather than
  /// below — "Get up to / ₹55,000" is a sentence, "₹55,000 / Get up to" is
  /// two fragments.
  final String? trailingCaption;

  final bool selected;
  final VoidCallback? onTap;

  /// Draws the row dimmed and refuses the tap, but keeps it in the list: an
  /// option that vanished is an option a shopper will go looking for.
  final bool unavailable;

  /// A thumbnail at the head of the row — a phone shot in the model list.
  final Widget? leading;

  const RadioCard({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.trailingNote,
    this.trailingCaption,
    this.selected = false,
    this.onTap,
    this.unavailable = false,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final enabled = !unavailable && onTap != null;

    final titleColor = unavailable ? colors.textDisabled : colors.textPrimary;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      enabled: enabled,
      label: [
        title,
        ?subtitle,
        ?trailing,
        if (unavailable) 'unavailable',
      ].join(', '),
      child: ExcludeSemantics(
        child: AppPressable(
          onTap: enabled ? onTap : null,
          isButton: false,
          enforceMinTap: false,
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.standard),
            curve: AppMotion.curve,
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s16,
              vertical: AppSpacing.s12,
            ),
            decoration: BoxDecoration(
              color: selected ? colors.surfaceSelected : colors.surface,
              borderRadius: AppRadius.buttonR,
              border: Border.all(
                color: selected ? colors.actionPrimary : colors.border,
                width: AppSize.hairline,
              ),
            ),
            child: Row(
              children: [
                _Radio(selected: selected, unavailable: unavailable),
                const SizedBox(width: AppSpacing.s12),
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: AppSpacing.s12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.label.copyWith(color: titleColor),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: AppSpacing.s4 / 2),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.caption,
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.s12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (trailingCaption != null)
                        Text(trailingCaption!, style: text.caption),
                      Text(
                        trailing!,
                        style: text.label.copyWith(color: titleColor),
                      ),
                      if (trailingNote != null)
                        Text(trailingNote!, style: context.text.caption),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The radio mark. Drawn rather than taken from Material so it carries the
/// app's own border weights and has no ripple of its own.
class _Radio extends StatelessWidget {
  final bool selected;
  final bool unavailable;

  const _Radio({required this.selected, required this.unavailable});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ring = unavailable
        ? colors.borderHairline
        : selected
        ? colors.actionPrimary
        : colors.borderStrong;

    return AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.standard),
      curve: AppMotion.curve,
      height: AppSize.icon,
      width: AppSize.icon,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: ring, width: selected ? 6 : 1.5),
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A plain list row with a hairline under it: the model list in the exchange
/// flow, a settings row, a brand.
///
/// Where [RadioCard] is a choice, this is a destination — so it carries a
/// chevron rather than a radio, and the rows are divided by a rule rather than
/// each being boxed. A list of forty phones in forty boxes is forty times more
/// ink than it needs.
/// ─────────────────────────────────────────────────────────────────────────────
class OptionRow extends StatelessWidget {
  final String title;
  final String? subtitle;

  /// Right-aligned. In the model list this is "Get up to ₹24,000".
  final String? trailing;

  final Widget? leading;
  final VoidCallback? onTap;

  /// Draws the hairline under the row. Off for the last row in a group, where
  /// the group's own edge is the line.
  final bool divided;

  /// Hides the chevron, for a row that does something in place rather than
  /// going somewhere.
  final bool showChevron;

  const OptionRow({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.leading,
    this.onTap,
    this.divided = true,
    this.showChevron = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    return AppPressable(
      onTap: onTap,
      semanticLabel: [title, ?subtitle, ?trailing].join(', '),
      enforceMinTap: false,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
        decoration: BoxDecoration(
          border: divided
              ? Border(
                  bottom: BorderSide(
                    color: colors.borderHairline,
                    width: AppSize.hairline,
                  ),
                )
              : null,
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: AppSpacing.s12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.label,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: AppSpacing.s4 / 2),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.caption,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.s12),
              Text(
                trailing!,
                style: text.caption.copyWith(
                  color: colors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (showChevron) ...[
              const SizedBox(width: AppSpacing.s4),
              Icon(
                Icons.chevron_right_rounded,
                size: AppSize.iconLg,
                color: colors.borderStrong,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A row that can be ticked, where [RadioCard] is a row that can be chosen.
///
/// Same box, same height, same tap target; a square mark rather than a round
/// one, because the shape is the only thing telling a seller that they may
/// pick several of these and only one of those.
/// ─────────────────────────────────────────────────────────────────────────────
class CheckRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool checked;
  final VoidCallback? onTap;

  const CheckRow({
    super.key,
    required this.title,
    this.subtitle,
    this.checked = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    return Semantics(
      checked: checked,
      enabled: onTap != null,
      label: [title, ?subtitle].join(', '),
      child: ExcludeSemantics(
        child: AppPressable(
          onTap: onTap,
          isButton: false,
          enforceMinTap: false,
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.standard),
            curve: AppMotion.curve,
            constraints: const BoxConstraints(minHeight: AppSize.minTap),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s16,
              vertical: AppSpacing.s12,
            ),
            decoration: BoxDecoration(
              color: checked ? colors.surfaceSelected : colors.surface,
              borderRadius: AppRadius.buttonR,
              border: Border.all(
                color: checked ? colors.actionPrimary : colors.border,
                width: AppSize.hairline,
              ),
            ),
            child: Row(
              children: [
                _Tick(checked: checked),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.label,
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.caption,
                        ),
                    ],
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

class _Tick extends StatelessWidget {
  final bool checked;

  const _Tick({required this.checked});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.micro),
      curve: AppMotion.curve,
      width: AppSize.swatchSm,
      height: AppSize.swatchSm,
      decoration: BoxDecoration(
        color: checked ? colors.actionPrimary : colors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.s4 + 2),
        border: Border.all(
          color: checked ? colors.actionPrimary : colors.borderStrong,
          width: AppSize.hairline,
        ),
      ),
      child: checked
          ? Icon(
              Icons.check_rounded,
              size: AppSize.iconSm,
              color: colors.onActionPrimary,
            )
          : null,
    );
  }
}
