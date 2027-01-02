import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/animations/animated_empty_state.dart';
import '../../../common/widgets/common.dart';
import '../../../common/widgets/design/icon_states.dart';
import '../../../common/widgets/device_picker.dart';
import '../../../common/widgets/shimmer.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/fit_labels.dart';
import '../../repair_landing/widgets/repair_brand_card.dart';
import '../../shell/widgets/sky_page.dart';
import '../../shell/widgets/sky_sheet_page.dart';
import 'sell_how.dart';
import 'sell_phone_card.dart';
import 'sell_top.dart';

/// Step 1: the phones everybody is selling, the brands, and what happens next.
class SellBrandPage extends StatelessWidget {
  final String title;

  /// The search. It is the same one on the page of the phones.
  final Widget search;
  final ValueChanged<Map<String, dynamic>> onModel;

  const SellBrandPage({
    super.key,
    required this.title,
    required this.search,
    required this.onModel,
  });

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DevicePickerViewModel>();
    final back = SkyPage.canGoBack(context);
    SellTop top(SkyInk ink) =>
        SellTop(title: title, label: 'Brand', ink: ink, back: back);

    return SkyPage(
      topHeight: (context, ink) => top(ink).heightOf(context),
      darkUnder: AppSell.darkUnder,
      list: (context, ink, scroll) {
        final inset = MediaQuery.paddingOf(context);
        final sides = SkySheetPage.sides(context);
        Widget sided(Widget child) => Padding(padding: sides, child: child);
        final nothing = _nothing(vm);
        return CustomScrollView(
          controller: scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.only(top: inset.top),
              sliver: SliverList.list(
                children: [sided(top(ink)), sided(search)],
              ),
            ),
            if (nothing != null)
              SliverFillRemaining(hasScrollBody: false, child: nothing)
            else
              SliverPadding(
                padding: EdgeInsets.only(
                  bottom: AppSell.pageFoot + inset.bottom,
                ),
                sliver: SliverList.list(children: _body(context, vm, sided)),
              ),
          ],
        );
      },
    );
  }

  /// The page has no phones to offer.
  Widget? _nothing(DevicePickerViewModel vm) {
    if (vm.brandsError case final error?) {
      return ErrorView(error, onRetry: vm.init);
    }
    if (vm.brandsLoading) return null;
    // The shop lists a brand here only once one of its phones has a price. With
    // none at all, the page would be a gap over promises it cannot keep.
    if (vm.brands.isNotEmpty || vm.popular.isNotEmpty) return null;
    return IconEmptyState(
      kind: EmptyStateKind.search,
      title: 'Not available right now',
      message:
          'We cannot give a price for old phones yet. '
          'Please check again soon.',
      actionLabel: 'Try again',
      onAction: vm.init,
      compact: true,
    );
  }

  List<Widget> _body(
    BuildContext context,
    DevicePickerViewModel vm,
    Widget Function(Widget child) sided,
  ) {
    if (vm.brandsLoading) {
      return [
        const SizedBox(height: AppSell.sectionTop),
        sided(
          const Shimmer(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ShimmerLine(width: 180, height: 20),
            ),
          ),
        ),
        const SizedBox(height: AppSell.sectionGap),
        sided(const _Brands(brands: null)),
      ];
    }
    return [
      if (vm.popular.isNotEmpty) ...[
        sided(const SellHeading('Popular right now')),
        _Popular(models: vm.popular, onModel: onModel),
      ],
      if (vm.brands.isNotEmpty) ...[
        sided(const SellHeading('Choose your brand')),
        sided(_Brands(brands: vm.brands)),
      ],
      sided(const SellHeading('How it works')),
      sided(const SellHow()),
    ];
  }
}

/// A heading on a page that sells a phone.
class SellHeading extends StatelessWidget {
  final String words;

  /// A line under it, and a few words at the other end of its row.
  final String? hint;
  final String? end;

  /// The first on its page: the page has its own room over it.
  final bool first;

  const SellHeading(
    this.words, {
    super.key,
    this.hint,
    this.end,
    this.first = false,
  });

  @override
  Widget build(BuildContext context) {
    final name = Semantics(
      header: true,
      child: Text(words, style: AppSell.section(context.text)),
    );
    return Padding(
      padding: EdgeInsets.only(
        top: first ? 0 : AppSell.sectionTop,
        bottom: AppSell.sectionGap,
      ),
      child: hint == null && end == null
          ? name
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: name),
                    if (end case final end?)
                      Text(end, style: AppSell.sectionEnd(context.text)),
                  ],
                ),
                if (hint case final hint?) ...[
                  const SizedBox(height: AppSell.sectionHintTop),
                  Text(hint, style: AppSell.sectionHint(context.text)),
                ],
              ],
            ),
    );
  }
}

/// Shortcuts straight to a phone, in one row: a block of them that goes on for
/// three rows is no shortcut past the brands.
class _Popular extends StatelessWidget {
  final List<dynamic> models;
  final ValueChanged<Map<String, dynamic>> onModel;

  const _Popular({required this.models, required this.onModel});

  @override
  Widget build(BuildContext context) {
    final names = [for (final model in models) '${model['display_name']}'];
    final row = SellPhoneRow.of(context, names: names, width: AppSell.popular);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: SkySheetPage.sides(context),
      child: Row(
        spacing: AppSell.gap,
        children: [
          for (final (i, raw) in models.indexed)
            SellPhoneCard(
              model: Map<String, dynamic>.from(raw as Map),
              name: names[i],
              row: row,
              onTap: onModel,
            ),
        ],
      ),
    );
  }
}

/// Three in a row. None is chosen beforehand.
class _Brands extends StatelessWidget {
  /// Null while they are being asked for.
  final List<dynamic>? brands;

  const _Brands({required this.brands});

  static const _waiting = 6;

  @override
  Widget build(BuildContext context) {
    final brands = this.brands;
    return LayoutBuilder(
      builder: (context, box) {
        final style = AppRepair.cardName(context.text);
        final scaler = MediaQuery.textScalerOf(context);
        final columns = AppRepair.cards(
          box.maxWidth,
          scaler.scale(style.fontSize!) / style.fontSize!,
        );
        final words = fitLabels(
          context,
          labels: [for (final brand in brands ?? const []) '${brand['name']}'],
          style: style,
          room:
              (box.maxWidth - AppSell.brandGap * (columns - 1)) / columns -
              AppRepair.brandBigSide * 2,
        );
        return GridView.builder(
          shrinkWrap: true,
          clipBehavior: Clip.none,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: brands?.length ?? _waiting,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: AppSell.brandGap,
            crossAxisSpacing: AppSell.brandGap,
            mainAxisExtent:
                AppSell.brand -
                AppRepair.brandBigName +
                AppMarket.line(style, words),
          ),
          itemBuilder: (context, i) => brands == null
              ? const Shimmer(child: ShimmerBox(radius: AppRepair.flowCardR))
              : RepairBrandCard(
                  brand: Map<String, dynamic>.from(brands[i] as Map),
                  words: words,
                  onTap: (brand) {
                    AppHaptics.tap();
                    context.read<DevicePickerViewModel>().selectBrand(brand);
                  },
                ),
        );
      },
    );
  }
}
