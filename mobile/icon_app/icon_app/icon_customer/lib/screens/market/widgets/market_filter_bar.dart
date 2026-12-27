import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_navigation.dart';
import '../../../common/widgets/common.dart';
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';
import '../market_view_model.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The search on the Marketplace page: one white pill with the filters inside it.
///
/// The page has it twice, in its header and in the bar over a scrolled list, but
/// there is only one field to type in. [field] is that field, given to whichever
/// of the two is on show; it moves across with its cursor and its keyboard. The
/// other draws the same words standing still.
/// ─────────────────────────────────────────────────────────────────────────────
class MarketSearch extends StatelessWidget {
  static const hint = 'Search iPhone 15, Galaxy S24...';

  final TextEditingController controller;
  final Widget? field;
  final int filterCount;
  final VoidCallback onFilters;

  /// Tapping beside the words, on the magnifying glass.
  final VoidCallback? onFocus;

  const MarketSearch({
    super.key,
    required this.controller,
    required this.filterCount,
    required this.onFilters,
    this.field,
    this.onFocus,
  });

  static double heightOf(BuildContext context) =>
      AppSize.control * chromeScale(context);

  @override
  Widget build(BuildContext context) => MarketSearchPill(
    filterCount: filterCount,
    onFilters: onFilters,
    onIcon: onFocus,
    child:
        field ??
        ExcludeSemantics(
          child: ValueListenableBuilder(
            valueListenable: controller,
            builder: (context, value, _) => Align(
              alignment: Alignment.centerLeft,
              child: value.text.isEmpty
                  ? const MarketSearchHint(hint)
                  : Text(
                      value.text,
                      maxLines: 1,
                      style: AppMarket.typed(context.text),
                    ),
            ),
          ),
        ),
  );
}

/// The one field that is typed in; see [MarketSearch].
class MarketSearchInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focus;
  final VoidCallback onSubmitted;

  const MarketSearchInput({
    super.key,
    required this.controller,
    required this.focus,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final style = AppMarket.typed(context.text);
      final line = AppMarket.line(style, MediaQuery.textScalerOf(context));
      final height = MarketSearch.heightOf(context);
      return TextField(
        controller: controller,
        focusNode: focus,
        onSubmitted: (_) => onSubmitted(),
        textInputAction: TextInputAction.search,
        style: style,
        cursorColor: context.market.mark,
        decoration: InputDecoration(
          hintText: MarketSearch.hint,
          hintMaxLines: 1,
          hintStyle: _hintStyle(context, MarketSearch.hint, box.maxWidth),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          isDense: true,
          filled: false,
          // The whole height of the pill takes the tap, not only the words.
          contentPadding: EdgeInsets.symmetric(vertical: (height - line) / 2),
        ),
      );
    },
  );
}

/// The words of a search nothing has been typed into, a little smaller where the
/// phone's text size would cut them.
class MarketSearchHint extends StatelessWidget {
  final String words;

  /// How much smaller than drawn they may get before they are cut.
  final double least;

  const MarketSearchHint(this.words, {super.key, this.least = 1});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Text(
      words,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: _hintStyle(context, words, box.maxWidth, least: least),
    ),
  );
}

TextStyle _hintStyle(
  BuildContext context,
  String words,
  double room, {
  double least = 1,
}) {
  final style = AppMarket.hint(context.text);
  final scaler = MediaQuery.textScalerOf(context);
  final width = labelWidth(context, words, style, scaler);
  final fit = (room / (width + 1)).clamp(
    AppMarket.shrink(style, scaler) * least,
    1.0,
  );
  return style.copyWith(fontSize: style.fontSize! * fit);
}

/// The pill: a magnifying glass, [child], a thin line and the filters.
class MarketSearchPill extends StatelessWidget {
  final int filterCount;
  final VoidCallback onFilters;
  final VoidCallback? onIcon;
  final Widget child;

  const MarketSearchPill({
    super.key,
    required this.filterCount,
    required this.onFilters,
    required this.child,
    this.onIcon,
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: AppRadius.chipR,
      border: Border.all(
        color: context.market.fieldEdge,
        width: AppSize.hairline,
      ),
    ),
    child: SizedBox(
      height: MarketSearch.heightOf(context),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppMasthead.maxTextScale,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onIcon,
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: AppSpacing.s16,
                    right: AppSpacing.s12,
                  ),
                  child: AppIcon(
                    AppGlyph.search,
                    size: AppSize.icon,
                    color: context.market.mark,
                  ),
                ),
              ),
            ),
            Expanded(child: Center(child: child)),
            const SizedBox(width: AppSpacing.s8),
            Center(
              child: SizedBox(
                height: AppSize.icon,
                width: AppSize.hairline,
                child: ColoredBox(color: context.market.fieldRule),
              ),
            ),
            AppPressable(
              onTap: onFilters,
              semanticLabel: filterCount > 0
                  ? 'Filters, $filterCount on'
                  : 'Filters',
              child: SizedBox(
                width: AppMarket.searchFilter,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AppIcon(
                      AppGlyph.filters,
                      size: AppSize.icon,
                      color: context.market.mark,
                    ),
                    if (filterCount > 0)
                      Transform.translate(
                        offset: const Offset(
                          AppMarket.filterBadgeOut,
                          -AppMarket.filterBadgeOut,
                        ),
                        child: Container(
                          width: AppMarket.filterBadge,
                          height: AppMarket.filterBadge,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: context.market.orange,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$filterCount',
                            textScaler: TextScaler.noScaling,
                            style: AppMarket.filterNumber(
                              context.text,
                              context.market.onOrange,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// One filter button. White, or dark blue while it is on.
class MarketChip extends StatelessWidget {
  final String label;
  final bool chosen;
  final VoidCallback onTap;
  final AppGlyph? glyph;

  /// A condition, for its dot.
  final String? condition;

  /// It opens a list of choices, and so has an arrow; chosen, it shows the
  /// choice. Any other one is on or off, and has a cross while it is on.
  final bool opens;

  /// One of a row of which one is always on. That cannot be taken off, so it has
  /// no cross.
  final bool oneOf;

  /// With a thin line and no shadow, on the white bar.
  final bool lined;

  const MarketChip({
    super.key,
    required this.label,
    required this.chosen,
    required this.onTap,
    this.glyph,
    this.condition,
    this.opens = false,
    this.oneOf = false,
    this.lined = false,
  });

  @override
  Widget build(BuildContext context) {
    final ink = chosen ? context.market.onFill : AppMarket.ink(context.text);
    final after = chosen
        ? (opens || oneOf ? null : AppGlyph.close)
        : (opens ? AppGlyph.chevronDown : null);
    return MergeSemantics(
      child: Semantics(
        selected: chosen,
        child: AppPressable(
          onTap: () {
            AppHaptics.tap();
            onTap();
          },
          semanticLabel: label,
          child: Center(
            widthFactor: 1,
            child: AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.press),
              height: AppMarket.chipHeight * chromeScale(context),
              padding: AppMarket.chipPad,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: chosen ? context.market.fill : context.colors.surface,
                borderRadius: AppRadius.chipR,
                border: lined && !chosen
                    ? Border.all(
                        color: context.market.fieldEdge,
                        width: AppSize.hairline,
                      )
                    : null,
                boxShadow: lined ? null : context.market.chipShadow,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (glyph != null) ...[
                    AppIcon(glyph!, size: AppMarket.chipIcon, color: ink),
                    const SizedBox(width: AppSpacing.s8),
                  ],
                  if (condition != null) ...[
                    ConditionDot(condition),
                    const SizedBox(width: AppSpacing.s8),
                  ],
                  Text(
                    label,
                    maxLines: 1,
                    style: AppMarket.chip(context.text).copyWith(color: ink),
                  ),
                  if (after != null) ...[
                    const SizedBox(width: AppSpacing.s8),
                    AppIcon(
                      after,
                      size: opens ? AppMarket.chipIcon : AppMarket.chipCross,
                      color: ink,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The row of filter buttons, in the header and in the white bar.
class MarketFilterRow extends StatelessWidget {
  final BrowseListingsViewModel state;
  final VoidCallback onPrice;
  final VoidCallback onBrand;
  final ScrollController scroll;
  final EdgeInsets side;
  final bool lined;

  const MarketFilterRow({
    super.key,
    required this.state,
    required this.onPrice,
    required this.onBrand,
    required this.scroll,
    required this.side,
    this.lined = false,
  });

  @override
  Widget build(BuildContext context) {
    final price = marketPriceName(state);
    final brand = marketBrandName(state);
    final custom = price == null ? marketCustomPrice(state) : null;
    final papers = state.hasBill && state.hasBox;

    Widget chip(
      String label, {
      required bool chosen,
      required VoidCallback onTap,
      AppGlyph? glyph,
      String? condition,
      String? opens,
    }) => MarketChip(
      // A button keeps its place in the row when one before it comes or goes.
      key: ValueKey(opens ?? label),
      label: label,
      chosen: chosen,
      onTap: onTap,
      glyph: glyph,
      condition: condition,
      opens: opens != null,
      lined: lined,
    );

    final chips = <Widget>[
      chip(
        price ?? 'Price',
        opens: 'Price',
        chosen: price != null,
        onTap: onPrice,
      ),
      chip(
        brand ?? 'Brand',
        opens: 'Brand',
        chosen: brand != null,
        onTap: onBrand,
      ),
      // These have no button of their own while they are off: they come from the
      // filter page, and are here to be seen and taken off again.
      if (custom != null)
        chip(custom, chosen: true, onTap: state.clearPriceRange),
      if (state.storage != null)
        chip(state.storage!, chosen: true, onTap: state.clearStorage),
      if (state.hasBill && !papers)
        chip('With bill', chosen: true, onTap: state.toggleHasBill),
      if (state.hasBox && !papers)
        chip('With box', chosen: true, onTap: state.toggleHasBox),
      chip(
        'Bill + Box',
        glyph: AppGlyph.archive,
        chosen: papers,
        onTap: state.toggleBillAndBox,
      ),
      chip(
        'iCON inspected',
        glyph: AppGlyph.shield,
        chosen: state.inspectedOnly,
        onTap: state.toggleInspected,
      ),
      for (final MapEntry(:key, :value) in kMarketplaceConditions.entries)
        chip(
          value.$1,
          condition: key,
          chosen: state.condition == key,
          onTap: () => state.toggleCondition(key),
        ),
    ];

    return SizedBox(
      height: AppMarket.chipsTap * chromeScale(context),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppMasthead.maxTextScale,
        child: ListView.separated(
          controller: scroll,
          scrollDirection: Axis.horizontal,
          padding: side,
          clipBehavior: Clip.none,
          itemCount: chips.length,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s8),
          itemBuilder: (_, i) => chips[i],
        ),
      ),
    );
  }
}

/// The prices the Price button offers.
const marketPrices = <({String name, String short, int? min, int? max})>[
  (name: 'Under ₹15,000', short: 'Under ₹15k', min: null, max: 15000),
  (name: '₹15,000 – ₹30,000', short: '₹15k–₹30k', min: 15000, max: 30000),
  (name: '₹30,000+', short: '₹30k+', min: 30000, max: null),
];

/// What the Price button says while one of its own prices is chosen.
String? marketPriceName(BrowseListingsViewModel state) {
  for (final p in marketPrices) {
    if (state.isBudgetSelected(p.min, p.max)) return p.short;
  }
  return null;
}

/// A price from the filter page, written in full, or null when there is none.
String? marketCustomPrice(BrowseListingsViewModel state) =>
    switch ((state.minPrice, state.maxPrice)) {
      (null, null) => null,
      (final min?, final max?) => '${inr(min)} – ${inr(max)}',
      (final min?, null) => '${inr(min)}+',
      (null, final max?) => 'Under ${inr(max)}',
    };

/// The name of the chosen brand, or null.
String? marketBrandName(BrowseListingsViewModel state) {
  if (state.brandId == null) return null;
  for (final brand in state.brands) {
    if (brand is Map && brand['id'] == state.brandId) return '${brand['name']}';
  }
  // Chosen, but its name has not come yet: the button must still look chosen.
  return 'Brand';
}

/// A sheet with one list to choose from. Answers with the index of the choice,
/// or null when it is closed without one. [notes] stand under the choices.
Future<int?> showMarketChoices(
  BuildContext context, {
  required String heading,
  required List<String> choices,
  required int? chosen,
  List<String>? notes,
}) => showModalBottomSheet<int>(
  context: context,
  backgroundColor: context.colors.surface,
  isScrollControlled: true,
  showDragHandle: false,
  useSafeArea: true,
  clipBehavior: Clip.antiAlias,
  shape: const RoundedRectangleBorder(borderRadius: AppMarket.sheetR),
  builder: (context) => _Choices(
    heading: heading,
    choices: choices,
    chosen: chosen,
    notes: notes,
  ),
);

/// The grip at the top of a sheet of the Marketplace.
class MarketSheetHandle extends StatelessWidget {
  const MarketSheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      margin: const EdgeInsets.only(top: AppSpacing.s12),
      width: AppMarket.handleSize.width,
      height: AppMarket.handleSize.height,
      decoration: BoxDecoration(
        color: context.market.handle,
        borderRadius: AppRadius.chipR,
      ),
    ),
  );
}

class _Choices extends StatelessWidget {
  final String heading;
  final List<String> choices;
  final int? chosen;
  final List<String>? notes;

  const _Choices({
    required this.heading,
    required this.choices,
    required this.chosen,
    this.notes,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * AppMarket.sheetShare,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MarketSheetHandle(),
            Padding(
              padding: AppMarket.sheetHeadPad,
              child: Semantics(
                header: true,
                child: Text(heading, style: AppMarket.sheetTitle(text)),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: AppMarket.sheetListPad,
                itemCount: choices.length,
                itemBuilder: (context, i) => _row(context, i),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, int i) {
    final on = i == chosen;
    final note = notes?[i];
    final words = Text(
      choices[i],
      style: AppMarket.choice(context.text, chosen: on),
    );
    return MergeSemantics(
      child: Semantics(
        selected: on,
        child: AppPressable(
          onTap: () => Navigator.pop(context, i),
          semanticLabel: note == null ? choices[i] : '${choices[i]}. $note',
          enforceMinTap: false,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: context.market.rule,
                  width: AppSize.hairline,
                ),
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppMarket.sheetRow),
              child: Row(
                children: [
                  Expanded(
                    child: note == null
                        ? words
                        : Padding(
                            padding: AppMarket.sheetNotePad,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                words,
                                Text(note, style: AppMarket.hint(context.text)),
                              ],
                            ),
                          ),
                  ),
                  if (on)
                    AppIcon(
                      AppGlyph.check,
                      size: AppSize.icon,
                      color: context.market.orange,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
