import 'package:flutter/material.dart';

import '../../../common/widgets/shimmer.dart';
import '../../../core/design.dart';
import '../../../theme/theme.dart';

/// Section-level skeleton loaders for progressive home page rendering.
class HomeSectionSkeleton extends StatelessWidget {
  final String sectionType;

  const HomeSectionSkeleton({super.key, required this.sectionType});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Padding(
        padding: IconSpace.screenH,
        child: switch (sectionType) {
          'banner_carousel' || 'large_promo_banner' => const ShimmerBox(
            width: double.infinity,
            height: 170,
            radius: BorderRadius.all(Radius.circular(16)),
          ),
          'mixed_category_grid' => Column(
            children: [
              Row(
                children: const [
                  Expanded(
                    child: ShimmerBox(
                      height: 98,
                      radius: BorderRadius.all(Radius.circular(16)),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: ShimmerBox(
                      height: 98,
                      radius: BorderRadius.all(Radius.circular(16)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: const [
                  Expanded(
                    child: ShimmerBox(
                      height: 98,
                      radius: BorderRadius.all(Radius.circular(16)),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: ShimmerBox(
                      height: 98,
                      radius: BorderRadius.all(Radius.circular(16)),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: ShimmerBox(
                      height: 98,
                      radius: BorderRadius.all(Radius.circular(16)),
                    ),
                  ),
                ],
              ),
            ],
          ),
          'quality_checks' => const ShimmerBox(
            width: double.infinity,
            height: 560,
            radius: BorderRadius.all(Radius.circular(AppRadius.sheet)),
          ),
          'service_links' => const Column(
            children: [
              ShimmerBox(
                width: double.infinity,
                height: AppHome.service,
                radius: AppRadius.panelR,
              ),
              SizedBox(height: AppSpacing.grid),
              Row(
                children: [
                  Expanded(
                    child: ShimmerBox(
                      height: AppHome.serviceTile,
                      radius: AppRadius.panelR,
                    ),
                  ),
                  SizedBox(width: AppSpacing.grid),
                  Expanded(
                    child: ShimmerBox(
                      height: AppHome.serviceTile,
                      radius: AppRadius.panelR,
                    ),
                  ),
                ],
              ),
            ],
          ),
          'budget_grid' => const ShimmerBox(
            width: double.infinity,
            height: 140,
            radius: BorderRadius.all(Radius.circular(14)),
          ),
          _ => const ShimmerProductGrid(
            count: 2,
            padding: EdgeInsets.zero,
            cardHeight: 260,
          ),
        },
      ),
    );
  }
}
