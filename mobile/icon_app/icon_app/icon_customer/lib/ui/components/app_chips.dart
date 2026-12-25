import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_pressable.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// A small uppercase label: "ICON RENEWED", "STORE", "STEP 2 OF 4".
///
/// Bronze and letterspaced. The spacing is what makes it read as a label rather
/// than as shouted text, and the caps are applied here rather than left to the
/// copy, so what reaches a screen reader is the word — "Store", not "S T O R E".
/// ─────────────────────────────────────────────────────────────────────────────
class Eyebrow extends StatelessWidget {
  final String label;

  /// Champagne instead of bronze, for an eyebrow on a dark card.
  final bool onInverse;

  const Eyebrow(this.label, {super.key, this.onInverse = false});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: Text(
          label.toUpperCase(),
          style: context.text.eyebrow.copyWith(
            color: onInverse ? colors.accentSoft : colors.accent,
          ),
        ),
      ),
    );
  }
}

/// How a filter chip is behaving.
enum AppChipState {
  /// Outlined, tappable.
  unselected,

  /// Black fill, white label.
  selected,

  /// Selected and removable: carries a × that clears it.
  removable,

  /// Dashed outline, dimmed, not tappable: "Pre-Owned · Coming soon".
  comingSoon,
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A filter pill.
///
/// One widget for all four states, because they are the same control answering
/// differently — a chip that is selected in one place and dashed in another
/// must still be the same size and sit on the same baseline, or a row of them
/// jumps as the filters change.
/// ─────────────────────────────────────────────────────────────────────────────
class AppFilterChip extends StatelessWidget {
  final String label;
  final AppChipState state;
  final VoidCallback? onTap;

  /// Called when the × is pressed, for [AppChipState.removable].
  final VoidCallback? onRemove;

  final IconData? icon;

  /// A count after the label — "iPhone 12", the number of matches.
  final int? count;

  /// Filled and without an edge, and a little taller: the series chips of the
  /// exchange flow, under a search field drawn the same way.
  final bool filled;

  const AppFilterChip({
    super.key,
    required this.label,
    this.state = AppChipState.unselected,
    this.onTap,
    this.onRemove,
    this.icon,
    this.count,
    this.filled = false,
  });

  bool get _isSelected =>
      state == AppChipState.selected || state == AppChipState.removable;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final disabled = state == AppChipState.comingSoon;

    final fg = disabled
        ? colors.textDisabled
        : _isSelected
        ? colors.onActionPrimary
        : colors.textPrimary;

    final body = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: AppSize.iconSm, color: fg),
          const SizedBox(width: AppSpacing.s4 + 2),
        ],
        Text(
          count == null ? label : '$label ($count)',
          style: context.text.buttonSmall.copyWith(color: fg),
        ),
        if (state == AppChipState.removable) ...[
          const SizedBox(width: AppSpacing.s4 + 2),
          // The × is inside the chip's own tap target rather than its own
          // 48 dp one: a removable chip is small and a second full target
          // beside it would swallow the chip's.
          Icon(Icons.close_rounded, size: AppSize.iconSm, color: fg),
        ],
      ],
    );

    final chip = AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.standard),
      curve: AppMotion.curve,
      height: filled ? AppExchange.chip : AppSize.chip,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      // No alignment: a Container that is given one expands to fill the width
      // it is offered, which inside a Wrap is the whole row. The Row below is
      // MainAxisSize.min and the fixed height centres it, so the chip stays
      // the width of its own label.
      decoration: ShapeDecoration(
        color: _isSelected
            ? colors.actionPrimary
            : filled
            ? colors.surfaceMuted
            : colors.surface,
        shape: disabled
            ? _DashedStadiumBorder(color: colors.borderStrong)
            : filled
            ? const StadiumBorder()
            : StadiumBorder(
                side: BorderSide(
                  color: _isSelected ? colors.actionPrimary : colors.border,
                  width: AppSize.hairline,
                ),
              ),
      ),
      child: body,
    );

    if (disabled) {
      return Semantics(
        label: '$label, coming soon',
        enabled: false,
        child: ExcludeSemantics(child: chip),
      );
    }

    return Semantics(
      button: true,
      selected: _isSelected,
      label: state == AppChipState.removable ? 'Remove $label' : label,
      child: ExcludeSemantics(
        child: AppPressable(
          onTap: state == AppChipState.removable ? onRemove : onTap,
          isButton: false,
          enforceMinTap: false,
          child: SizedBox(
            height: AppSize.minTap,
            // widthFactor: a bare Center fills the width it is offered too.
            child: Center(widthFactor: 1, child: chip),
          ),
        ),
      ),
    );
  }
}

/// A stadium outline drawn as a dash, for "Coming soon".
///
/// Dashed rather than greyed because grey alone says "disabled", and this is
/// not disabled — it is a category the store does not stock yet, which is worth
/// showing rather than hiding.
class _DashedStadiumBorder extends OutlinedBorder {
  final Color color;

  const _DashedStadiumBorder({required this.color})
    : super(side: BorderSide.none);

  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.all(AppSize.hairline);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(
        RRect.fromRectAndRadius(
          rect.deflate(AppSize.hairline),
          Radius.circular(rect.shortestSide / 2),
        ),
      );

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()
    ..addRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(rect.shortestSide / 2)),
    );

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSize.hairline
      ..color = color;
    final path = getOuterPath(rect.deflate(AppSize.hairline / 2));
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(
          metric.extractPath(d, (d + 4).clamp(0, metric.length)),
          paint,
        );
        d += 8;
      }
    }
  }

  @override
  OutlinedBorder copyWith({BorderSide? side}) =>
      _DashedStadiumBorder(color: color);

  @override
  ShapeBorder scale(double t) => _DashedStadiumBorder(color: color);

  @override
  bool operator ==(Object other) =>
      other is _DashedStadiumBorder && other.color == color;

  @override
  int get hashCode => color.hashCode;
}

/// ─────────────────────────────────────────────────────────────────────────────
/// One reassurance: a glyph and three or four words.
///
/// "12-month warranty", "50+ quality checks", "7-day replacement", "Free
/// delivery". The words come from the server, because the warranty the business
/// offers is the business's to state — the app does not invent a period.
///
/// [stacked] is the card the home page shows four of: the glyph in a tinted
/// disc over two centred lines, on a white tile of its own. Laid flat in a
/// single bounded strip, four reassurances read as one undifferentiated band
/// of small print; four tiles make each promise a thing you can land on, and
/// the disc gives the glyph somewhere to sit rather than floating over the
/// words. Inline — on a product page, beside a price — it stays a row.
/// ─────────────────────────────────────────────────────────────────────────────
class TrustChip extends StatelessWidget {
  final IconData icon;
  final String label;

  /// Draws the card form rather than the inline row.
  final bool stacked;

  const TrustChip({
    super.key,
    required this.icon,
    required this.label,
    this.stacked = false,
  });

  /// The disc behind the glyph on a card.
  static const discSize = 40.0;

  /// The card's side padding, and it is deliberately small.
  ///
  /// Four cards, three 8 dp gaps and a 16 dp page margin leave 76 dp a card on
  /// a 360 dp phone, and "Replacement" — the longest word any of these labels
  /// has ever contained — measures 70 dp at the size below. Anything more than
  /// 2 breaks it across two lines as "Replace / ment". The card is wide, the
  /// gaps do the separating, and the text keeps the room it needs.
  static const _sidePad = 2.0;

  /// The label size: one step under [AppTextStyles.caption], for the same
  /// reason. At 12 the longest label does not fit a quarter of a 360 dp
  /// screen, whatever the padding.
  static const _labelSize = 11.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    if (!stacked) {
      return Semantics(
        label: label,
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: AppSize.icon, color: colors.accent),
              const SizedBox(width: AppSpacing.s8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.caption.copyWith(color: colors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: _sidePad,
            vertical: AppSpacing.s12,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.cardR,
          ),
          // Painted over the card rather than built into its decoration,
          // because a border in `decoration` eats 2 dp of the inner width and
          // the longest label has about that much to spare. The edge matters:
          // under a palette whose page ground is the same white as a card
          // (Onyx, Cobalt) the tile would otherwise be invisible and the
          // strip would read as four floating discs.
          foregroundDecoration: BoxDecoration(
            borderRadius: AppRadius.cardR,
            border: Border.all(
              color: colors.borderHairline,
              width: AppSize.hairline,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: discSize,
                width: discSize,
                decoration: BoxDecoration(
                  // The page ground, lifted onto the white tile: the disc has
                  // to separate from the card without becoming a second
                  // accent. Four orange discs in a row would outshout the one
                  // orange mark the page is allowed.
                  color: colors.surfaceSelected,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    icon,
                    size: AppSize.icon,
                    color: colors.actionPrimary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                // No ellipsis, deliberately: the card is sized so the longest
                // label the catalogue has ever carried fits two lines at 360
                // dp, and reflows to two columns rather than truncating when
                // the text setting is turned up. A promise nobody can read in
                // full is worse than no promise at all, so if this ever does
                // overflow it should be visible, not tidied away.
                style: text.caption.copyWith(
                  fontSize: _labelSize,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The trust strip: four reassurances across the width, a card each.
///
/// They are laid out as equal columns rather than as a scrolling row, so the
/// fourth one is visible rather than implied, and they stretch to a common
/// height so the four tiles square off however long the words run. Each label
/// gets two lines, which is what "12-month warranty" needs at 1.3x text — the
/// strip used to truncate it to "12-month warr…", a reassurance nobody can
/// read.
class TrustRow extends StatelessWidget {
  /// `{'icon': IconData, 'label': String}` per item, in the server's order.
  final List<({IconData icon, String label})> items;

  const TrustRow({super.key, required this.items});

  /// The glyph for one of the labels the server sends.
  static IconData glyphFor(String key) => switch (key) {
    'warranty' => Icons.verified_user_outlined,
    'checks' || 'quality' || 'tested' => Icons.fact_check_outlined,
    'replacement' || 'returns' => Icons.autorenew_rounded,
    'delivery' || 'shipping' => Icons.local_shipping_outlined,
    'payment' || 'secure' => Icons.lock_outline_rounded,
    'battery' || 'health' => Icons.battery_full_rounded,
    _ => Icons.check_circle_outline_rounded,
  };

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    // Four across is the design, and it holds down to 360 dp — but only at
    // the default text size. Turned up, "replacement" is wider than a quarter
    // of the screen however the padding is spent, and a four-up row answers
    // by breaking it as "repl / acement" and then ellipsising it. Two across
    // gives every label twice the width, which is enough at any setting the
    // platform offers. Four promises in two rows still read as four promises;
    // a truncated one does not read at all.
    final scale = MediaQuery.textScalerOf(context).scale(TrustChip._labelSize);
    final columns = items.length > 2 && scale > TrustChip._labelSize * 1.15
        ? 2
        : items.length;

    final rows = <List<({IconData icon, String label})>>[
      for (var i = 0; i < items.length; i += columns)
        items.sublist(
          i,
          i + columns > items.length ? items.length : i + columns,
        ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) const SizedBox(height: AppSpacing.s8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < columns; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: i < rows[r].length
                        ? TrustChip(
                            icon: rows[r][i].icon,
                            label: rows[r][i].label,
                            stacked: true,
                          )
                        // A ragged last row keeps its columns, so the cards
                        // above it do not widen out of alignment.
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
