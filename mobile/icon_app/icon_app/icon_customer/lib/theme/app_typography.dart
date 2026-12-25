import 'package:flutter/material.dart';

import 'app_colors.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The type scale. Two families, seventeen roles, no ad-hoc sizes.
///
/// A widget asks for `context.text.price`, never for a `fontSize`. Sizes are in
/// logical pixels and scale with the platform text-size setting — nothing here
/// pins a `textScaler`, so a shopper who reads at 1.3x gets 1.3x.
///
/// Colours come from [AppColors], so a palette swap re-colours the type with
/// everything else.
/// ─────────────────────────────────────────────────────────────────────────────
@immutable
class AppTextStyles extends ThemeExtension<AppTextStyles> {
  /// Headlines, titles and section headings. Inter Tight is the tighter,
  /// display-weight cut of Inter; it is what gives a 32 px headline its
  /// density.
  ///
  /// Until the Inter Tight faces are bundled in `assets/fonts`, [fallback]
  /// keeps every one of these styles rendering in Inter rather than dropping to
  /// the platform default — the metrics shift a little, the design does not
  /// break.
  static const displayFamily = 'Inter Tight';

  /// Everything else: body, prices, labels, buttons.
  static const textFamily = 'Inter';

  /// Tried in order when a glyph or a family is missing.
  static const fallback = <String>[textFamily];

  /// The onboarding headline and any number that is the whole point of the
  /// screen.
  final TextStyle display;

  /// The exchange quote: one price, as big as the screen allows.
  final TextStyle displayHero;

  /// A screen title, and the product name on a product page.
  final TextStyle title;

  /// A screen title where the page also carries a stepper or a tab bar
  /// above it and 28 would crowd them.
  final TextStyle titleSmall;

  /// A section heading: "Today's deals", "Best sellers".
  final TextStyle section;

  /// A small uppercase label above a heading, and the STORE mark. Bronze.
  /// Set [TextStyle.color] aside and the letter-spacing is what makes it read
  /// as a label rather than as text.
  final TextStyle eyebrow;

  /// Running text.
  final TextStyle body;

  /// Running text in a dense row, where 15 would wrap.
  final TextStyle bodySmall;

  /// Running text that carries the answer rather than the explanation.
  final TextStyle bodyStrong;

  /// A product name on a card. Clamped to two lines by the card, not here.
  final TextStyle productName;

  /// The selling price on a card or a row.
  final TextStyle price;

  /// The selling price on a product page.
  final TextStyle priceLarge;

  /// The struck-through MRP beside a price.
  final TextStyle priceWas;

  /// Metadata, helper text, the condition line under a product name.
  final TextStyle caption;

  /// An emphasised label inside a control, and a list-row title.
  final TextStyle label;

  /// A button label.
  final TextStyle button;

  /// The label of a chip or a compact button.
  final TextStyle buttonSmall;

  /// The numeral in a count badge — the 2 on the cart circle.
  ///
  /// 10 px, below the 11 px floor for anything a shopper has to *read*,
  /// because this is a numeral rather than a label: it is never the only place
  /// the count appears, and the screen reader is given it in words.
  final TextStyle badge;

  const AppTextStyles({
    required this.display,
    required this.displayHero,
    required this.title,
    required this.titleSmall,
    required this.section,
    required this.eyebrow,
    required this.body,
    required this.bodySmall,
    required this.bodyStrong,
    required this.productName,
    required this.price,
    required this.priceLarge,
    required this.priceWas,
    required this.caption,
    required this.label,
    required this.button,
    required this.buttonSmall,
    required this.badge,
  });

  /// Builds the scale against a palette. The only place a size or a weight is
  /// written down.
  factory AppTextStyles.of(AppColors c) {
    TextStyle base(
      String family,
      double size,
      double leading,
      int weight,
      double spacing,
      Color color,
    ) {
      return TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: size,
        height: leading / size,
        fontWeight: FontWeight.values[weight ~/ 100 - 1],
        letterSpacing: spacing,
        color: color,
        leadingDistribution: TextLeadingDistribution.even,
      );
    }

    return AppTextStyles(
      display: base(displayFamily, 32, 38, 700, -0.8, c.textPrimary),
      displayHero: base(displayFamily, 44, 50, 700, -1.0, c.textPrimary),
      title: base(displayFamily, 28, 34, 700, -0.6, c.textPrimary),
      titleSmall: base(displayFamily, 22, 28, 700, -0.5, c.textPrimary),
      section: base(displayFamily, 22, 28, 700, -0.5, c.textPrimary),
      eyebrow: base(textFamily, 11, 16, 700, 1.4, c.accent),
      body: base(textFamily, 15, 22, 400, 0.0, c.textSecondary),
      bodySmall: base(textFamily, 14, 20, 400, 0.0, c.textSecondary),
      bodyStrong: base(textFamily, 15, 22, 500, 0.0, c.textPrimary),
      productName: base(textFamily, 15, 20, 500, -0.1, c.textPrimary),
      price: base(textFamily, 19, 24, 700, -0.4, c.textPrimary),
      priceLarge: base(textFamily, 30, 36, 700, -0.7, c.textPrimary),
      // textTertiary, not textDisabled. The struck MRP is content — the number
      // the saving is measured against — and at 13px textDisabled lands at
      // 3.25:1 on white, under the 4.5:1 floor. It is not a disabled control,
      // so WCAG's exemption for those does not cover it. The strike, the size
      // and the weight already say "superseded" without borrowing contrast to
      // do it; textTertiary reads at 5.05:1.
      priceWas: base(textFamily, 13, 18, 400, 0.0, c.textTertiary).copyWith(
        decoration: TextDecoration.lineThrough,
        decorationColor: c.textTertiary,
      ),
      caption: base(textFamily, 12, 16, 500, 0.0, c.textTertiary),
      label: base(textFamily, 14, 20, 600, -0.1, c.textPrimary),
      button: base(textFamily, 16, 20, 600, -0.1, c.textPrimary),
      buttonSmall: base(textFamily, 15, 20, 600, -0.1, c.textPrimary),
      badge: base(textFamily, 10, 12, 700, 0.0, c.textPrimary),
    );
  }

  @override
  AppTextStyles copyWith({
    TextStyle? display,
    TextStyle? displayHero,
    TextStyle? title,
    TextStyle? titleSmall,
    TextStyle? section,
    TextStyle? eyebrow,
    TextStyle? body,
    TextStyle? bodySmall,
    TextStyle? bodyStrong,
    TextStyle? productName,
    TextStyle? price,
    TextStyle? priceLarge,
    TextStyle? priceWas,
    TextStyle? caption,
    TextStyle? label,
    TextStyle? button,
    TextStyle? buttonSmall,
    TextStyle? badge,
  }) {
    return AppTextStyles(
      display: display ?? this.display,
      displayHero: displayHero ?? this.displayHero,
      title: title ?? this.title,
      titleSmall: titleSmall ?? this.titleSmall,
      section: section ?? this.section,
      eyebrow: eyebrow ?? this.eyebrow,
      body: body ?? this.body,
      bodySmall: bodySmall ?? this.bodySmall,
      bodyStrong: bodyStrong ?? this.bodyStrong,
      productName: productName ?? this.productName,
      price: price ?? this.price,
      priceLarge: priceLarge ?? this.priceLarge,
      priceWas: priceWas ?? this.priceWas,
      caption: caption ?? this.caption,
      label: label ?? this.label,
      button: button ?? this.button,
      buttonSmall: buttonSmall ?? this.buttonSmall,
      badge: badge ?? this.badge,
    );
  }

  @override
  AppTextStyles lerp(AppTextStyles? other, double t) {
    if (other == null) return this;
    TextStyle s(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return AppTextStyles(
      display: s(display, other.display),
      displayHero: s(displayHero, other.displayHero),
      title: s(title, other.title),
      titleSmall: s(titleSmall, other.titleSmall),
      section: s(section, other.section),
      eyebrow: s(eyebrow, other.eyebrow),
      body: s(body, other.body),
      bodySmall: s(bodySmall, other.bodySmall),
      bodyStrong: s(bodyStrong, other.bodyStrong),
      productName: s(productName, other.productName),
      price: s(price, other.price),
      priceLarge: s(priceLarge, other.priceLarge),
      priceWas: s(priceWas, other.priceWas),
      caption: s(caption, other.caption),
      label: s(label, other.label),
      button: s(button, other.button),
      buttonSmall: s(buttonSmall, other.buttonSmall),
      badge: s(badge, other.badge),
    );
  }
}
