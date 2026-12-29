import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/common.dart';
import '../../../state/cart_state.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/fit_labels.dart';
import '../../cart/cart_screen.dart';
import '../../shell/widgets/sky_count_button.dart';
import '../../shell/widgets/sky_sheet_page.dart';

/// The search between Back and the bag: a white pill with the filters at its end.
class PhonesSearch extends StatelessWidget {
  static const hint = 'Search phones, brands...';
  static const hintShort = 'Search phones...';

  final TextEditingController controller;
  final VoidCallback onChanged;
  final VoidCallback onSubmitted;
  final VoidCallback onFilters;

  /// How many filters are on.
  final int filters;

  const PhonesSearch({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onFilters,
    required this.filters,
  });

  @override
  Widget build(BuildContext context) => Container(
    height: AppPhones.search,
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: AppPhones.searchR,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(width: AppPhones.searchStart),
        AppIcon(
          AppGlyph.search,
          size: AppSize.icon,
          color: context.market.mark,
        ),
        const SizedBox(width: AppPhones.searchGap),
        Expanded(child: LayoutBuilder(builder: _field)),
        const SizedBox(width: AppPhones.searchEnd),
        Center(
          child: SizedBox(
            height: AppSize.icon,
            width: AppSize.hairline,
            child: ColoredBox(color: context.market.fieldRule),
          ),
        ),
        _filters(context),
      ],
    ),
  );

  Widget _field(BuildContext context, BoxConstraints box) {
    final (hint, hintStyle) = _hint(context, box.maxWidth);
    // Nothing typed yet: the line is as high as the hint, which so stands in the
    // middle of it.
    final typed = AppMarket.typed(context.text);
    final style = controller.text.isEmpty
        ? typed.copyWith(fontSize: hintStyle.fontSize)
        : typed;
    final scaler = MediaQuery.textScalerOf(context);
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      onSubmitted: (_) => onSubmitted(),
      textInputAction: TextInputAction.search,
      style: style,
      cursorColor: context.market.mark,
      decoration: InputDecoration(
        hintText: hint,
        hintMaxLines: 1,
        hintStyle: hintStyle,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        isDense: true,
        filled: false,
        // The whole height of the pill takes the tap, not only the words.
        contentPadding: EdgeInsets.symmetric(
          vertical: (AppPhones.search - AppMarket.line(style, scaler)) / 2,
        ),
      ),
    );
  }

  /// The words that have room, a little smaller where that keeps them whole.
  (String, TextStyle) _hint(BuildContext context, double room) {
    final style = AppMarket.hint(context.text);
    final scaler = MediaQuery.textScalerOf(context);
    double fit(String words) =>
        (room / (labelWidth(context, words, style, scaler) + 2)).clamp(0, 1);
    final long = fit(hint);
    final least = AppMarket.shrink(style, scaler) * AppPhones.hintLeast;
    final (words, size) = long >= least
        ? (hint, long)
        : (hintShort, fit(hintShort));
    return (words, style.copyWith(fontSize: style.fontSize! * size));
  }

  Widget _filters(BuildContext context) => AppPressable(
    onTap: () {
      AppHaptics.tap();
      onFilters();
    },
    semanticLabel: filters > 0 ? 'Filters, $filters on' : 'Filters',
    child: SizedBox(
      width: AppPhones.filters,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AppIcon(
            AppGlyph.filters,
            size: AppSize.icon,
            color: context.market.mark,
          ),
          if (filters > 0)
            Transform.translate(
              offset: AppPhones.markAt,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.market.saved,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(dimension: AppPhones.mark),
              ),
            ),
        ],
      ),
    ),
  );
}

/// The bag, with how many phones are in it.
class PhonesBag extends StatelessWidget {
  const PhonesBag({super.key});

  @override
  Widget build(BuildContext context) {
    final count = context.select<CartState, int>((cart) => cart.count);
    return Padding(
      padding: const EdgeInsets.only(left: AppPhones.bagGap),
      child: SkyCountButton(
        glyph: AppGlyph.bag,
        count: count,
        label: switch (count) {
          0 => 'Bag',
          1 => 'Bag, 1 phone',
          _ => 'Bag, $count phones',
        },
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const CartScreen()),
        ),
      ),
    );
  }
}

/// What the list is, how many phones are in it and how they are sorted: on the
/// sky, or on the page itself where the screen is low.
class PhonesHeading extends StatelessWidget {
  final String title;

  /// Empty while it is not known.
  final String count;

  /// Null while there is nothing to count and to sort.
  final String? sort;
  final VoidCallback onSort;

  /// On the sky. Null on the page.
  final SkyInk? ink;

  const PhonesHeading({
    super.key,
    required this.title,
    required this.count,
    required this.sort,
    required this.onSort,
    this.ink,
  });

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: AppMasthead.maxTextScale,
    child: Builder(builder: _build),
  );

  Widget _build(BuildContext context) {
    final text = context.text;
    final scaler = MediaQuery.textScalerOf(context);
    final words = ink?.words ?? AppMarket.ink(text);
    final quiet =
        ink?.words.withValues(alpha: AppRepair.stepQuiet) ??
        AppMarket.quiet(text);
    final counted = AppPhones.count(text, quiet);

    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppPhones.titleFoot),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                // Whole on its one line, also in large text. A long one does not
                // make the top lower.
                child: SizedBox(
                  height: AppMarket.line(AppPhones.title(text, words), scaler),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      maxLines: 1,
                      style: AppPhones.title(text, words),
                    ),
                  ),
                ),
              ),
              // Its line is there before the number is.
              if (sort != null)
                SizedBox(
                  height: AppMarket.line(counted, scaler),
                  child: Text(count, maxLines: 1, style: counted),
                ),
            ],
          ),
        ),
        // Its touch area reaches from the foot of the title to the page.
        if (sort case final sort?)
          Positioned(
            left:
                labelWidth(context, count, counted, scaler) + AppPhones.sortGap,
            right: 0,
            bottom: 0,
            height: AppPhones.sort,
            child: Align(
              alignment: Alignment.centerRight,
              child: AppPressable(
                onTap: () {
                  AppHaptics.tap();
                  onSort();
                },
                semanticLabel: 'Sort by, $sort',
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppPhones.sortIconGap,
                    children: [
                      AppIcon(
                        AppGlyph.sort,
                        size: AppPhones.sortIcon,
                        color: ink?.marks ?? context.market.mark,
                      ),
                      Text(
                        sort,
                        maxLines: 1,
                        style: AppPhones.sortWords(text, words),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
