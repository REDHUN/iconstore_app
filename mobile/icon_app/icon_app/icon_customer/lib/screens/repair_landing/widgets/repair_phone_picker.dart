import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/shimmer.dart';
import '../../../core/colors/app_colors.dart';

/// 3x2 grid of top brands with brand logo images and "View More >" action (iCON styled).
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
    if (loading) {
      return GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.15,
        children: [
          for (var i = 0; i < 6; i++)
            const Shimmer(
              child: ShimmerBox(radius: BorderRadius.all(Radius.circular(16))),
            ),
        ],
      );
    }

    if (error != null && brands.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'Could not load brands.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      );
    }

    if (brands.isEmpty) {
      return const Text(
        'No brands available yet.',
        style: TextStyle(color: AppColors.textSecondary),
      );
    }

    final top = brands.take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: top.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.15,
          ),
          itemBuilder: (_, i) {
            final b = Map<String, dynamic>.from(top[i] as Map);
            final logo = b['logo']?.toString();
            final name = '${b['name']}';
            return Material(
              color: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  AppHaptics.tap();
                  onTapBrand(b);
                },
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: (logo != null && logo.isNotEmpty)
                      ? Center(child: NetImage(logo, height: 48))
                      : Center(
                          child: Text(
                            name,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Center(
          child: TextButton.icon(
            onPressed: () {
              AppHaptics.tap();
              onViewMore();
            },
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.chevron_right_rounded, size: 18),
            label: const Text(
              'View More',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ),
      ],
    );
  }
}
