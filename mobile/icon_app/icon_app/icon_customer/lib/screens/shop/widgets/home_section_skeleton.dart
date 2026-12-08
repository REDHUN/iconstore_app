import 'package:flutter/material.dart';

import '../../../common/widgets/shimmer.dart';
import '../../../core/design.dart';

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
