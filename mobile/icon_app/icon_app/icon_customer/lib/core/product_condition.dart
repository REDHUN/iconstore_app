import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// The conditions a phone is offered in.
///
/// This exists because the same question — "is this phone new, renewed, or
/// pre-owned?" — was being answered in four places with four different rules,
/// and one of them was wrong: a substring test for `new` matches
/// `iCON Re-new-ed`, so the store's own refurbished programme was being
/// painted with the Brand New chip on every product card on the home page.
///
/// One rule, one set of colours, one set of words. The order of the tests is
/// the whole point: *renewed* is checked before *new*, because every label for
/// the middle condition contains the word for the first one.
enum ProductCondition {
  /// Factory sealed. `phone_type == 'new'`.
  brandNew,

  /// Certified refurbished — the store's own programme.
  /// `phone_type == 'refurbished'`.
  renewed,

  /// Second-hand.
  ///
  /// No longer a store phone type — the Store sells Brand New and iCON
  /// Renewed, and nothing else. This stays as the bucket for a phone that is
  /// neither: a marketplace listing, which carries a seller's grade rather
  /// than a type, and any payload whose words name no condition at all.
  /// Without it such a listing would fall into Brand New, which is a claim
  /// the app would be making on a stranger's behalf.
  preOwned;

  /// The condition of one product-card payload.
  ///
  /// Prefers `phone_type`, which the API sends as `new` or `refurbished` and
  /// is authoritative. Falls back to whatever label the payload
  /// carries, so a marketplace listing — which has a `condition_label` or a
  /// `grade` but no type — still resolves.
  static ProductCondition of(Map<String, dynamic> product) => fromText(
    product['phone_type'],
    fallback:
        product['phone_type_label'] ??
        product['condition_label'] ??
        product['grade'],
  );

  /// The condition named by [value], or by [fallback] when [value] says
  /// nothing. Matching is on substrings, because the text may be either a
  /// machine key (`refurbished`) or storefront wording (`iCON Renewed`).
  static ProductCondition fromText(Object? value, {Object? fallback}) {
    final primary = _key(value);
    final resolved = primary.isNotEmpty ? primary : _key(fallback);
    if (resolved.isEmpty) return ProductCondition.preOwned;

    // Renewed first. 'renewed' contains 'new', so the reverse order is the
    // bug this enum was written to remove.
    if (resolved.contains('refurb') || resolved.contains('renew')) {
      return ProductCondition.renewed;
    }
    if (resolved.contains('new') || resolved.contains('sealed')) {
      return ProductCondition.brandNew;
    }
    return ProductCondition.preOwned;
  }

  static String _key(Object? v) {
    if (v == null) return '';
    final s = '$v'.trim().toLowerCase();
    return (s == 'null' || s == 'false') ? '' : s;
  }

  /// The storefront's own wording, matching
  /// `STOREFRONT_PHONE_TYPE_LABELS` on the server. Used only where the payload
  /// carries no label of its own; a label the server sent always wins, so the
  /// back office stays in charge of the words.
  String get label => switch (this) {
    ProductCondition.brandNew => 'Brand New',
    ProductCondition.renewed => 'iCON Renewed',
    ProductCondition.preOwned => 'Pre-Owned',
  };

  /// The chip fill.
  Color get chipBackground => switch (this) {
    ProductCondition.brandNew => AppTokens.chipNewBackground,
    ProductCondition.renewed => AppTokens.chipRenewedBackground,
    ProductCondition.preOwned => AppTokens.chipUsedBackground,
  };

  /// The chip's text and glyph colour. Each pair clears 4.5:1 on its own fill.
  Color get chipForeground => switch (this) {
    ProductCondition.brandNew => AppTokens.chipNewText,
    ProductCondition.renewed => AppTokens.chipRenewedText,
    ProductCondition.preOwned => AppTokens.chipUsedText,
  };

  /// The glyph that stands for this condition wherever one is drawn beside or
  /// instead of the words — so the three are told apart without relying on
  /// colour alone.
  IconData get glyph => switch (this) {
    ProductCondition.brandNew => Icons.inventory_2_rounded,
    ProductCondition.renewed => Icons.verified_user_rounded,
    ProductCondition.preOwned => Icons.groups_rounded,
  };

  /// Whether this is the store's own programme, which the Shop by Condition
  /// row draws on the brand surface so it has a focal point.
  bool get isOwnProgramme => this == ProductCondition.renewed;
}
