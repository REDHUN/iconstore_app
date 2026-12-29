import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/device_picker.dart';
import '../../../common/widgets/shimmer.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../repair_landing/widgets/repair_chosen.dart' show RepairPill;
import '../../repair_landing/widgets/repair_step_page.dart';
import 'sell_phone_card.dart';

/// Step 2: the phones of one brand, or the ones a search found.
class SellModelPage extends StatelessWidget {
  final String title;
  final Widget search;
  final ValueChanged<Map<String, dynamic>> onModel;

  const SellModelPage({
    super.key,
    required this.title,
    required this.search,
    required this.onModel,
  });

  /// How many stand there while the phones are being asked for.
  static const _waiting = 6;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DevicePickerViewModel>();
    final brand = vm.selectedBrand;
    return RepairStepPage(
      title: brand == null ? title : 'Which ${brand['name']} phone?',
      step: 2,
      steps: AppSell.steps,
      label: 'Model',
      child: LayoutBuilder(
        builder: (context, box) {
          final sides = RepairStepPage.sides(context);
          final ready = !vm.modelsLoading && vm.modelsError == null;
          final series = ready ? vm.seriesOptions : const <String>[];
          return CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: sides.copyWith(top: AppSell.pageTop),
                sliver: SliverToBoxAdapter(child: search),
              ),
              if (series.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.only(top: AppSell.pillsTop),
                  sliver: SliverToBoxAdapter(
                    child: _Series(series: series, sides: sides),
                  ),
                ),
              if (!vm.modelsLoading && vm.modelsError != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorView(vm.modelsError!, onRetry: vm.loadModels),
                )
              else
                SliverPadding(
                  padding: sides.copyWith(
                    top: series.isEmpty
                        ? AppSell.phonesTopAlone
                        : AppSell.phonesTop,
                    bottom:
                        AppSell.pageFoot + MediaQuery.paddingOf(context).bottom,
                  ),
                  sliver: _phones(context, vm, box.maxWidth - sides.horizontal),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _phones(BuildContext context, DevicePickerViewModel vm, double width) {
    final models = vm.modelsLoading ? const [] : vm.visibleModels;
    if (!vm.modelsLoading && models.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s32),
          child: Text(
            'No models found.\nTry another search.',
            textAlign: TextAlign.center,
            style: AppRepair.hint(context.text),
          ),
        ),
      );
    }

    final style = AppSell.phoneName(context.text);
    final columns = AppSell.phones(
      width,
      MediaQuery.textScalerOf(context).scale(style.fontSize!) / style.fontSize!,
    );
    final brand = vm.selectedBrand?['name'];
    final names = [
      for (final model in models)
        withoutBrand('${model['display_name']}', brand),
    ];
    final each = (width - AppSell.gap * (columns - 1)) / columns;
    final count = vm.modelsLoading ? _waiting : models.length;
    return SliverList.separated(
      itemCount: (count / columns).ceil(),
      separatorBuilder: (_, _) => const SizedBox(height: AppSell.gap),
      itemBuilder: (context, line) {
        final from = line * columns;
        final to = math.min(from + columns, count);
        // Phones side by side are as high as each other.
        final row = SellPhoneRow.of(
          context,
          names: vm.modelsLoading ? const [] : names.sublist(from, to),
          width: each,
        );
        return Row(
          spacing: AppSell.gap,
          children: [
            for (var i = from; i < to; i++)
              if (vm.modelsLoading)
                Shimmer(
                  child: ShimmerBox(
                    width: row.width,
                    height: row.height,
                    radius: AppSell.phoneR,
                  ),
                )
              else
                SellPhoneCard(
                  model: Map<String, dynamic>.from(models[i] as Map),
                  name: names[i],
                  row: row,
                  onTap: onModel,
                ),
          ],
        );
      },
    );
  }
}

/// "All models", and one button for each series.
class _Series extends StatelessWidget {
  final List<String> series;
  final EdgeInsets sides;

  const _Series({required this.series, required this.sides});

  @override
  Widget build(BuildContext context) {
    final vm = context.read<DevicePickerViewModel>();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: sides,
      child: Row(
        spacing: AppRepair.pillGap,
        children: [
          for (final value in [null, ...series])
            Builder(
              builder: (context) => RepairPill(
                label: value ?? 'All models',
                chosen: vm.series == value,
                onTap: () {
                  AppHaptics.tap();
                  vm.selectSeries(value);
                  // One that is half off the screen comes to the middle.
                  Scrollable.ensureVisible(
                    context,
                    alignment: 0.5,
                    duration: AppMotion.of(context, AppMotion.standard),
                    curve: AppMotion.curve,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
