import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_pressable.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The search box, and the filter button beside it.
///
/// 48 high, white, hairline edge. It pins to the top of the home page when the
/// page scrolls, so search is never more than a glance away — which is why the
/// field itself does no scrolling or sizing of its own: whatever pins it owns
/// that, and the field just fills the width it is given.
///
/// [readOnly] is how the home page uses it: tapping does not open a keyboard in
/// place, it pushes the search screen. The same widget then runs for real there.
/// ─────────────────────────────────────────────────────────────────────────────
class SearchField extends StatelessWidget {
  final TextEditingController? controller;
  final String hint;

  /// Tapped rather than typed in. The home page's field is a button that looks
  /// like a field; the search screen's is a field.
  final bool readOnly;

  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final bool autofocus;

  /// Draws the filter button to the right. Null hides it.
  final VoidCallback? onFilter;

  /// Draws a mic at the right-hand end of the field. Null hides it.
  ///
  /// It is a second way into search rather than a second control: a shopper
  /// who reaches for the mic is asking to say a model name, and that is the
  /// search screen's job either way.
  final VoidCallback? onVoice;

  /// Overrides the filter button's fill.
  ///
  /// The home page's field sits on the navy masthead, where the palette's
  /// [AppColors.accent] — picked to read on white — goes muddy. The screen
  /// passes the inverse accent; everywhere else this stays null.
  final Color? filterColor;

  /// How many filters are on, shown on the filter button. A shopper who has
  /// filtered and forgotten needs to see that the list they are looking at is
  /// not the whole list.
  final int activeFilterCount;

  const SearchField({
    super.key,
    this.controller,
    this.hint = 'Search phones, brands, models',
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.autofocus = false,
    this.onFilter,
    this.onVoice,
    this.filterColor,
    this.activeFilterCount = 0,
  });

  /// The field's height at the text scale in [context].
  ///
  /// A fixed 48 sliced the hint's descenders off at a large text setting, and
  /// the clear glyph with it. The field grows with the type it contains — and
  /// stops growing at 1.6x, past which an ever-taller search field costs more
  /// of the page than it returns.
  static double heightOf(BuildContext context) {
    final style = context.text.body;
    final scale =
        (MediaQuery.textScalerOf(context).scale(style.fontSize!) /
                style.fontSize!)
            .clamp(1.0, 1.6);
    return AppSize.control * scale;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final hasText = (controller?.text ?? '').isNotEmpty;

    final field = Container(
      height: heightOf(context),
      decoration: BoxDecoration(
        color: colors.surface,
        // A stadium, not a soft square: on the masthead the field is the one
        // white shape in a row of navy, and a pill is what tells it apart
        // from the square filter button sitting right beside it.
        borderRadius: AppRadius.chipR,
        border: Border.all(color: colors.border, width: AppSize.hairline),
      ),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.s12),
          Icon(
            Icons.search_rounded,
            size: AppSize.icon,
            color: colors.textTertiary,
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: readOnly
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      hasText ? controller!.text : hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: hasText
                          ? text.body.copyWith(color: colors.textPrimary)
                          : text.body.copyWith(color: colors.textTertiary),
                    ),
                  )
                : TextField(
                    controller: controller,
                    autofocus: autofocus,
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                    textInputAction: TextInputAction.search,
                    style: text.body.copyWith(color: colors.textPrimary),
                    cursorColor: colors.actionPrimary,
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: text.body.copyWith(color: colors.textTertiary),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isDense: true,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
          ),
          if (hasText && onClear != null)
            AppPressable(
              onTap: onClear,
              semanticLabel: 'Clear search',
              child: Icon(
                Icons.close_rounded,
                size: AppSize.icon,
                color: colors.textTertiary,
              ),
            )
          else if (onVoice != null)
            AppPressable(
              onTap: onVoice,
              enforceMinTap: false,
              semanticLabel: 'Search by voice',
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s4,
                ),
                child: Icon(
                  Icons.mic_none_rounded,
                  size: AppSize.iconLg,
                  color: colors.textSecondary,
                ),
              ),
            )
          else
            const SizedBox(width: AppSpacing.s12),
          if (onVoice != null) const SizedBox(width: AppSpacing.s8),
        ],
      ),
    );

    final Widget searchPart = readOnly
        ? AppPressable(
            onTap: onTap,
            semanticLabel: hasText ? 'Search, ${controller!.text}' : hint,
            enforceMinTap: false,
            child: field,
          )
        : field;

    if (onFilter == null) return searchPart;

    return Row(
      children: [
        Expanded(child: searchPart),
        const SizedBox(width: AppSpacing.s8),
        _FilterButton(
          count: activeFilterCount,
          onTap: onFilter!,
          color: filterColor,
        ),
      ],
    );
  }
}

/// The square button beside the field. Filled black once a filter is on, so the
/// state is legible without reading the count.
class _FilterButton extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  final Color? color;

  const _FilterButton({required this.count, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final active = count > 0;
    final fill = color ?? colors.accent;

    return AppPressable(
      onTap: onTap,
      enforceMinTap: false,
      semanticLabel: active ? 'Filters, $count active' : 'Filters',
      child: Container(
        height: AppSize.control,
        width: AppSize.control,
        decoration: BoxDecoration(
          color: active ? colors.actionPrimary : fill,
          borderRadius: AppRadius.buttonR,
        ),
        child: Stack(
          children: [
            Center(
              child: Icon(
                Icons.tune_rounded,
                size: AppSize.icon,
                color: active ? colors.onActionPrimary : colors.onAccent,
              ),
            ),
            if (active)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: AppRadius.chipR,
                  ),
                  child: Text(
                    '$count',
                    style: context.text.badge.copyWith(color: colors.onAccent),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
