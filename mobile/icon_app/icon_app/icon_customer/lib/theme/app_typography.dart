import 'package:flutter/material.dart';

import 'app_colors.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The type scale. Two families, twenty-two roles, no ad-hoc sizes.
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
  /// Headlines, titles and section headings.
  ///
  /// **Never a price.** Instrument Sans has no ₹ sign: the symbol would fall
  /// back to Inter beside digits that did not, and the one thing on the page
  /// that has to look exact would be set in two typefaces. Every price role
  /// below is in [textFamily].
  ///
  /// A ₹ inside a heading the server wrote ("Phones under ₹10,000") is the case
  /// [fallback] is for: the sign comes from Inter and nothing goes missing.
  static const displayFamily = 'Instrument Sans';

  /// Everything else: body, prices, labels, buttons.
  static const textFamily = 'Inter';

  /// Tried in order when a glyph or a family is missing.
  static const fallback = <String>[textFamily];

  /// The product name on its own page.
  final TextStyle display;

  /// The exchange quote: one price, as big as the screen allows. Inter,
  /// because it is a price.
  final TextStyle displayHero;

  /// A screen title, and the line under the home page's hero card.
  final TextStyle title;

  /// The title of an exchange or sell step, over the four progress lines.
  final TextStyle flowTitle;

  /// A screen title where the page also carries a stepper or a tab bar
  /// above it and 28 would crowd them.
  final TextStyle titleSmall;

  /// A section heading: "Today's deals", "Best sellers".
  final TextStyle section;

  /// A heading inside a page that already has a title: "Highlights" on a
  /// product, "Popular right now" in the exchange flow.
  final TextStyle sectionSmall;

  /// The name on a category tile, and the Brand New / iCON Renewed tabs.
  final TextStyle cardTitle;

  /// A small uppercase label above a heading, and the STORE mark. Bronze.
  /// Set [TextStyle.color] aside and the letter-spacing is what makes it read
  /// as a label rather than as text.
  final TextStyle eyebrow;

  /// STORE beside the mark on the masthead: capitals, widely spaced, light.
  final TextStyle serviceWord;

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

  /// The selling price under a tinted home card, where the photo is the point.
  final TextStyle priceSmall;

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
    required this.flowTitle,
    required this.titleSmall,
    required this.section,
    required this.sectionSmall,
    required this.cardTitle,
    required this.eyebrow,
    required this.serviceWord,
    required this.body,
    required this.bodySmall,
    required this.bodyStrong,
    required this.productName,
    required this.price,
    required this.priceLarge,
    required this.priceSmall,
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
      display: base(displayFamily, 32, 38, 600, -0.8, c.textPrimary),
      displayHero: base(textFamily, 44, 50, 700, -1.0, c.textPrimary),
      title: base(displayFamily, 28, 32, 600, -0.6, c.textPrimary),
      flowTitle: base(displayFamily, 26, 32, 600, -0.5, c.textPrimary),
      titleSmall: base(displayFamily, 22, 28, 600, -0.4, c.textPrimary),
      section: base(displayFamily, 22, 28, 600, -0.4, c.textPrimary),
      sectionSmall: base(displayFamily, 20, 26, 600, -0.4, c.textPrimary),
      cardTitle: base(displayFamily, 17, 22, 600, -0.2, c.textPrimary),
      eyebrow: base(textFamily, 11, 16, 700, 1.4, c.accent),
      serviceWord: base(textFamily, 15, 20, 400, 3.9, c.textPrimary),
      body: base(textFamily, 15, 22, 400, 0.0, c.textSecondary),
      bodySmall: base(textFamily, 14, 20, 400, 0.0, c.textSecondary),
      bodyStrong: base(textFamily, 15, 22, 500, 0.0, c.textPrimary),
      productName: base(textFamily, 15, 20, 500, -0.1, c.textPrimary),
      price: base(textFamily, 19, 24, 700, -0.4, c.textPrimary),
      priceLarge: base(textFamily, 30, 36, 700, -0.7, c.textPrimary),
      priceSmall: base(textFamily, 16, 22, 600, -0.2, c.textPrimary),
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
    TextStyle? flowTitle,
    TextStyle? titleSmall,
    TextStyle? section,
    TextStyle? sectionSmall,
    TextStyle? cardTitle,
    TextStyle? eyebrow,
    TextStyle? serviceWord,
    TextStyle? body,
    TextStyle? bodySmall,
    TextStyle? bodyStrong,
    TextStyle? productName,
    TextStyle? price,
    TextStyle? priceLarge,
    TextStyle? priceSmall,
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
      flowTitle: flowTitle ?? this.flowTitle,
      titleSmall: titleSmall ?? this.titleSmall,
      section: section ?? this.section,
      sectionSmall: sectionSmall ?? this.sectionSmall,
      cardTitle: cardTitle ?? this.cardTitle,
      eyebrow: eyebrow ?? this.eyebrow,
      serviceWord: serviceWord ?? this.serviceWord,
      body: body ?? this.body,
      bodySmall: bodySmall ?? this.bodySmall,
      bodyStrong: bodyStrong ?? this.bodyStrong,
      productName: productName ?? this.productName,
      price: price ?? this.price,
      priceLarge: priceLarge ?? this.priceLarge,
      priceSmall: priceSmall ?? this.priceSmall,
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
      flowTitle: s(flowTitle, other.flowTitle),
      titleSmall: s(titleSmall, other.titleSmall),
      section: s(section, other.section),
      sectionSmall: s(sectionSmall, other.sectionSmall),
      cardTitle: s(cardTitle, other.cardTitle),
      eyebrow: s(eyebrow, other.eyebrow),
      serviceWord: s(serviceWord, other.serviceWord),
      body: s(body, other.body),
      bodySmall: s(bodySmall, other.bodySmall),
      bodyStrong: s(bodyStrong, other.bodyStrong),
      productName: s(productName, other.productName),
      price: s(price, other.price),
      priceLarge: s(priceLarge, other.priceLarge),
      priceSmall: s(priceSmall, other.priceSmall),
      priceWas: s(priceWas, other.priceWas),
      caption: s(caption, other.caption),
      label: s(label, other.label),
      button: s(button, other.button),
      buttonSmall: s(buttonSmall, other.buttonSmall),
      badge: s(badge, other.badge),
    );
  }
}
