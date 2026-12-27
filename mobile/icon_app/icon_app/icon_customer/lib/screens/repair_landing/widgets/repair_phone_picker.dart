import 'package:flutter/material.dart';

import '../../../common/widgets/brand_logo.dart';
import '../../../common/widgets/common.dart';
import '../../../common/widgets/shimmer.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/fit_labels.dart';
import 'repair_card.dart';

/// The first brands, each with its logo and its name, and "View more".
class RepairTopBrandsGrid extends StatelessWidget {
  final bool loading;
  final Object? error;
  final List<dynamic> brands;
  final ValueChanged<Map<String, dynamic>> onTapBrand;
  final VoidCallback onViewMore;
  final VoidCallback onRetry;

  const RepairTopBrandsGrid({
    super.key,
    required this.brands,
    required this.onTapBrand,
    required this.onViewMore,
    required this.onRetry,
    this.loading = false,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    if (!loading && error != null && brands.isEmpty) {
      return RepairCard(
        child: RepairLoadError(
          message: 'Could not load brands.',
          onRetry: onRetry,
        ),
      );
    }
    if (!loading && brands.isEmpty) {
      return Text(
        'No brands available yet.',
        style: AppRepair.hint(context.text),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(builder: (context, box) => _grid(context, box.maxWidth)),
        if (!loading) ...[
          const SizedBox(height: AppRepair.moreTop),
          RepairMore(
            what: 'brands',
            onTap: () {
              AppHaptics.tap();
              onViewMore();
            },
          ),
        ],
      ],
    );
  }

  Widget _grid(BuildContext context, double width) {
    final top = [
      if (!loading)
        for (final brand in brands.take(AppRepair.first))
          Map<String, dynamic>.from(brand as Map),
    ];
    final style = AppRepair.brand(context.text);
    final scaler = MediaQuery.textScalerOf(context);
    final columns = AppRepair.columns(
      width,
      scaler.scale(style.fontSize!) / style.fontSize!,
    );
    final words = fitLabels(
      context,
      labels: [for (final brand in top) '${brand['name']}'],
      style: style,
      room:
          (width - AppRepair.brandGap * (columns - 1)) / columns -
          AppRepair.brandSide * 2,
    );
    final name = AppMarket.line(style, words);
    final height = AppRepair.brandCard - AppRepair.brandName + name;

    return RepairGrid(
      count: loading ? AppRepair.first : top.length,
      columns: columns,
      gap: AppRepair.brandGap,
      lineGap: AppRepair.brandGap,
      builder: (context, i) => loading
          ? Shimmer(
              child: ShimmerBox(height: height, radius: AppRepair.brandR),
            )
          : AppPressable(
              onTap: () {
                AppHaptics.tap();
                onTapBrand(top[i]);
              },
              semanticLabel: '${top[i]['name']}',
              child: SizedBox(
                height: height,
                child: RepairCard(
                  radius: AppRepair.brandR,
                  padding: const EdgeInsets.fromLTRB(
                    AppRepair.brandSide,
                    AppRepair.brandTop,
                    AppRepair.brandSide,
                    AppRepair.brandNameFoot,
                  ),
                  child: Column(
                    children: [
                      Expanded(child: Center(child: BrandLogo(top[i]))),
                      Text(
                        '${top[i]['name']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textScaler: words,
                        style: style,
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
