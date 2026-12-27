import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/shimmer.dart';
import '../../../theme/theme.dart';

/// 4x2 grid of top brands with brand logo images, names, and "View more >" action (iCON styled).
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
    final cols = MediaQuery.sizeOf(context).width >= 640 ? 6 : 4;
    if (loading) {
      return GridView.count(
        crossAxisCount: cols,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.95,
        children: [
          for (var i = 0; i < 8; i++)
            const Shimmer(
              child: ShimmerBox(radius: BorderRadius.all(Radius.circular(14))),
            ),
        ],
      );
    }

    if (error != null && brands.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.colors.borderHairline),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Could not load brands.',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.colors.textSecondary),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      );
    }

    if (brands.isEmpty) {
      return Text(
        'No brands available yet.',
        style: TextStyle(color: context.colors.textSecondary),
      );
    }

    final top = brands.take(8).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: top.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.95,
          ),
          itemBuilder: (_, i) {
            final b = Map<String, dynamic>.from(top[i] as Map);
            final logo = b['logo']?.toString();
            final hasLogo = logo != null && logo.isNotEmpty;
            final name = '${b['name']}';
            return Material(
              color: context.colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: context.colors.borderHairline),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  AppHaptics.tap();
                  onTapBrand(b);
                },
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Center(
                          child: hasLogo
                              ? NetImage(logo, height: 34)
                              : Text(
                                  name.isNotEmpty
                                      ? name.substring(0, 1).toUpperCase()
                                      : '?',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: context.colors.mainInk,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: context.colors.textPrimary,
                        ),
                      ),
                    ],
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
              'View more',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            style: TextButton.styleFrom(
              foregroundColor: context.colors.mainInk,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ),
      ],
    );
  }
}
