import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../market/widgets/market_filter_bar.dart' show MarketSheetHandle;
import '../../search/search_filters.dart' show BudgetBand;
import '../../sell_start/widgets/sell_radio.dart';
import '../phone_budget.dart';

/// "Sort by": one of [options], by its key. Null when the sheet is closed without
/// a choice.
Future<String?> showPhonesSort(
  BuildContext context, {
  required Map<String, String> options,
  required String current,
}) => showAppSheet<String>(
  context: context,
  radius: AppPhones.sheetR,
  handle: const MarketSheetHandle(),
  builder: (_) => _Sort(options: options, current: current),
);

/// What "Show" was pressed with; no budget is an answer too.
typedef BudgetChoice = ({PhoneBudget? budget});

/// "Filters". Null when the sheet is closed, which changes nothing.
///
/// [total] is how many phones there are with [current], when that is known, and
/// [countWith] asks for another budget.
Future<BudgetChoice?> showPhonesFilters(
  BuildContext context, {
  required PhoneBudget? current,
  required int? total,
  required Future<int?> Function(PhoneBudget? budget) countWith,
}) => showAppSheet<BudgetChoice>(
  context: context,
  radius: AppPhones.sheetR,
  handle: const MarketSheetHandle(),
  builder: (_) =>
      _Filters(current: current, total: total, countWith: countWith),
);

/// A sheet with [name] over what scrolls, where the screen is too low for all of
/// it, and [foot] under that. Close and the buttons stay in sight.
class _Sheet extends StatelessWidget {
  final String name;
  final EdgeInsets pad;
  final Widget child;
  final Widget? foot;

  const _Sheet({
    required this.name,
    this.pad = EdgeInsets.zero,
    required this.child,
    this.foot,
  });

  @override
  Widget build(BuildContext context) {
    final end = SizedBox(
      height: AppPhones.sheetFoot + MediaQuery.viewPaddingOf(context).bottom,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(padding: AppPhones.sheetHead, child: SheetHead(name)),
        Flexible(
          child: SingleChildScrollView(
            padding: pad,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [child, if (foot == null) end],
            ),
          ),
        ),
        if (foot case final foot?) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: foot,
          ),
          end,
        ],
      ],
    );
  }
}

class _Sort extends StatelessWidget {
  final Map<String, String> options;
  final String current;

  const _Sort({required this.options, required this.current});

  @override
  Widget build(BuildContext context) => _Sheet(
    name: 'Sort by',
    pad: const EdgeInsets.fromLTRB(
      AppPhones.choiceSide,
      AppPhones.choicesTop,
      AppPhones.choiceSide,
      0,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(:key, :value) in options.entries)
          _row(context, key, value),
      ],
    ),
  );

  Widget _row(BuildContext context, String key, String words) {
    final chosen = key == current;
    void choose() {
      AppHaptics.tap();
      Navigator.pop(context, key);
    }

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: chosen,
      label: words,
      button: true,
      onTap: choose,
      excludeSemantics: true,
      child: AppPressable(
        onTap: choose,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppPhones.choice),
          padding: AppPhones.choicePad,
          decoration: BoxDecoration(
            color: chosen ? AppPhones.pale(context.colors) : null,
            borderRadius: AppPhones.choiceR,
          ),
          child: Row(
            children: [
              SellRadio(chosen: chosen),
              const SizedBox(width: AppPhones.choiceGap),
              Expanded(
                child: Text(
                  words,
                  style: AppPhones.choiceWords(context.text, chosen: chosen),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Filters extends StatefulWidget {
  final PhoneBudget? current;
  final int? total;
  final Future<int?> Function(PhoneBudget? budget) countWith;

  const _Filters({
    required this.current,
    required this.total,
    required this.countWith,
  });

  @override
  State<_Filters> createState() => _FiltersState();
}

class _FiltersState extends State<_Filters> {
  late PhoneBudget? _budget = widget.current;

  /// How many phones there are with it. Null while that is being asked for, and
  /// when it could not be told.
  late int? _count = widget.total;

  @override
  void initState() {
    super.initState();
    if (_count == null) _ask();
  }

  void _choose(PhoneBudget? budget) {
    if (budget == _budget) return;
    setState(() {
      _budget = budget;
      _count = budget == widget.current ? widget.total : null;
    });
    if (_count == null) _ask();
  }

  Future<void> _ask() async {
    final budget = _budget;
    final count = await widget.countWith(budget);
    // Another may have been chosen since.
    if (mounted && budget == _budget) setState(() => _count = count);
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.current;
    final own = current != null && current.band == null ? current : null;
    final bands = [for (final band in BudgetBand.all) PhoneBudget.band(band)];
    return _Sheet(
      name: 'Filters',
      pad: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppPhones.groupTop,
        AppSpacing.page,
        AppPhones.buttonsTop,
      ),
      foot: _buttons(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('Budget', style: AppPhones.group(context.text)),
          ),
          const SizedBox(height: AppPhones.budgetsTop),
          // The page was opened for one that is none of the others.
          if (own != null) ...[
            _tile(context, own),
            const SizedBox(height: AppPhones.budgetGap),
          ],
          for (var i = 0; i < bands.length; i += 2) ...[
            if (i > 0) const SizedBox(height: AppPhones.budgetGap),
            // Two side by side are as high as each other.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppPhones.budgetGap,
                children: [
                  for (final budget in bands.skip(i).take(2))
                    Expanded(child: _tile(context, budget)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, PhoneBudget budget) {
    final chosen = budget == _budget;
    void choose() {
      AppHaptics.tap();
      _choose(chosen ? null : budget);
    }

    return Semantics(
      selected: chosen,
      label: budget.label,
      button: true,
      onTap: choose,
      excludeSemantics: true,
      child: AppPressable(
        onTap: choose,
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.press),
          constraints: const BoxConstraints(minHeight: AppPhones.budget),
          padding: AppPhones.budgetPad,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: chosen
                ? context.market.fill
                : AppPhones.pale(context.colors),
            borderRadius: AppPhones.budgetR,
          ),
          child: Text(
            budget.label,
            textAlign: TextAlign.center,
            style: AppPhones.budgetWords(
              context.text,
              chosen ? context.market.onFill : AppMarket.ink(context.text),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buttons(BuildContext context) {
    final style = context.text.button;
    final scale =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) /
        style.fontSize!;
    final show = PrimaryButton(
      label: switch (_count) {
        null => 'Show phones',
        1 => 'Show 1 phone',
        final count => 'Show $count phones',
      },
      height: AppPhones.button,
      radius: AppPhones.buttonR,
      side: AppSpacing.s16,
      color: context.market.fill,
      restColor: AppRepair.rest(context.colors),
      onPressed: _count == 0
          ? null
          : () => Navigator.pop<BudgetChoice>(context, (budget: _budget)),
    );
    final clear = AppPressable(
      onTap: () {
        AppHaptics.tap();
        _choose(null);
      },
      semanticLabel: 'Clear',
      child: Container(
        height: AppPhones.button,
        padding: AppPhones.budgetPad,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppPhones.pale(context.colors),
          borderRadius: AppPhones.buttonR,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Clear',
            style: style.copyWith(color: AppMarket.ink(context.text)),
          ),
        ),
      ),
    );
    if (scale > AppPhones.buttonsScale) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppPhones.buttonGap,
        children: [show, clear],
      );
    }
    return Row(
      spacing: AppPhones.buttonGap,
      children: [
        SizedBox(width: AppPhones.clear, child: clear),
        Expanded(child: show),
      ],
    );
  }
}

/// The budget that is on, over the phones. A tap takes it off.
class PhonesBudgetPill extends StatelessWidget {
  final PhoneBudget budget;
  final VoidCallback onTap;

  const PhonesBudgetPill({
    super.key,
    required this.budget,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final words = AppPhones.warmWords(context.colors);
    return AppPressable(
      onTap: () {
        AppHaptics.tap();
        onTap();
      },
      semanticLabel: 'Take off ${budget.label}',
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppPhones.pill),
          padding: const EdgeInsets.only(
            left: AppPhones.pillStart,
            right: AppPhones.pillEnd,
          ),
          decoration: BoxDecoration(
            color: AppPhones.warm(context.colors),
            borderRadius: AppRadius.chipR,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppPhones.pillGap,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    budget.label,
                    maxLines: 1,
                    style: AppPhones.sortWords(context.text, words),
                  ),
                ),
              ),
              AppIcon(AppGlyph.close, size: AppPhones.pillCross, color: words),
            ],
          ),
        ),
      ),
    );
  }
}
