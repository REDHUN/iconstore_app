import 'package:flutter/material.dart';

import '../../core/product_condition.dart';
import '../../theme/theme.dart';

/// The ink a condition is drawn in, against a palette.
///
/// In Onyx & silver only one of the three is marked: iCON Renewed is the
/// store's own programme and gets the bronze, and Brand New and Pre-Owned are
/// told apart by their words and their glyph rather than by a colour each. That
/// is deliberate — three coloured chips on a card fight the product photograph,
/// which is the thing a shopper is actually looking at.
///
/// [ProductCondition.chipBackground] still exists for the screens that have not
/// been migrated; it is frozen to the Onyx palette and goes with them.
extension ConditionInk on ProductCondition {
  Color ink(AppColors colors) => switch (this) {
    ProductCondition.renewed => colors.accent,
    ProductCondition.brandNew => colors.textSecondary,
    ProductCondition.preOwned => colors.textTertiary,
  };

  /// The ink the *chip* form is set in, which is not the same answer.
  ///
  /// In running text the three conditions are told apart by their words and
  /// their glyph, and the bronze marks iCON Renewed as the store's own
  /// programme. A chip has no glyph and is read at a glance across a grid, so
  /// here each condition carries a colour of its own: green for a phone the
  /// store has certified, the primary for one that is new in its box, and the
  /// quiet role for pre-owned. Green rather than bronze because what the chip
  /// states is the *check*, not the programme.
  Color chipInk(AppColors colors) => switch (this) {
    ProductCondition.renewed => colors.success,
    ProductCondition.brandNew => colors.actionPrimary,
    ProductCondition.preOwned => colors.textSecondary,
  };

  /// The chip's fill: a wash of its own ink, never a saturated block. Two
  /// filled chips per row of cards is already as much colour as a grid of
  /// photographs can carry.
  Color chipGround(AppColors colors) => switch (this) {
    ProductCondition.renewed => colors.successWash,
    ProductCondition.brandNew => colors.surfaceSelected,
    ProductCondition.preOwned => colors.surfaceMuted,
  };
}

/// ─────────────────────────────────────────────────────────────────────────────
/// The one line under a product name that says what you are buying:
/// a glyph and "iCON Renewed", "Brand New", "Pre-Owned".
///
/// It is a line rather than a chip because a card carries two facts already —
/// the photograph and the price — and a filled chip makes a third thing
/// competing for the eye. The glyph is what tells the three apart where colour
/// does not.
///
/// The words come from the server when it sends them, so the back office stays
/// in charge of the wording; [ProductCondition.label] is only the fallback.
/// ─────────────────────────────────────────────────────────────────────────────
class ConditionLine extends StatelessWidget {
  final ProductCondition condition;

  /// The server's own wording, when it sent any.
  final String? label;

  /// Appended after a separator: storage on a product page's summary line,
  /// nothing on a card (the card has no storage line by design).
  final String? detail;

  /// Draws the words in a filled pill instead of on a glyph line.
  ///
  /// The card uses it, under the phone's name, where it has to be findable in
  /// a scan down a grid; the product page keeps the line, where it sits in
  /// running text beside the storage size.
  final bool chip;

  const ConditionLine({
    super.key,
    required this.condition,
    this.label,
    this.detail,
    this.chip = false,
  });

  /// From a product-card payload.
  factory ConditionLine.of(
    Map<String, dynamic> product, {
    String? detail,
    bool chip = false,
  }) {
    final text =
        product['phone_type_label'] ??
        product['condition_label'] ??
        product['grade'];
    return ConditionLine(
      condition: ProductCondition.of(product),
      label: text == null ? null : '$text',
      detail: detail,
      chip: chip,
    );
  }

  /// The chip's height at the text scale in [context], so a card can reserve
  /// the row before it knows what is in it.
  static double chipHeightOf(BuildContext context) {
    final style = context.text.caption;
    return MediaQuery.textScalerOf(context).scale(style.fontSize!) *
            (style.height ?? 1.2) +
        _chipPadV * 2;
  }

  static const _chipPadV = 3.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ink = condition.ink(colors);
    final words = label?.trim().isNotEmpty == true
        ? label!.trim()
        : condition.label;
    final full = detail == null ? words : '$words · $detail';

    if (chip) {
      return Semantics(
        label: full,
        child: ExcludeSemantics(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s8,
              vertical: _chipPadV,
            ),
            decoration: BoxDecoration(
              color: condition.chipGround(colors),
              borderRadius: AppRadius.chipR,
            ),
            child: Text(
              full,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.caption.copyWith(
                color: condition.chipInk(colors),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: full,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(condition.glyph, size: AppSize.iconSm, color: ink),
            const SizedBox(width: AppSpacing.s4 + 2),
            Flexible(
              child: Text(
                full,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.caption.copyWith(
                  color: ink,
                  fontWeight: condition == ProductCondition.renewed
                      ? FontWeight.w600
                      : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
