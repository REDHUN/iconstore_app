import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/design.dart';

/// Hero photo container with variant-aware discount pill badge.
class ProductHero extends StatelessWidget {
  final Map<String, dynamic> product;
  final int savingPct;
  final Object? heroTag;

  const ProductHero({
    super.key,
    required this.product,
    required this.savingPct,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    return Container(
      height: 300,
      decoration: BoxDecoration(
        color: d.card,
        borderRadius: BorderRadius.circular(IconRadius.xxl),
        border: Border.all(color: d.border),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Hero(
              tag: heroTag ?? 'product-image-${product['id']}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(IconRadius.xxl),
                child: NetImage(product['image']?.toString(), height: 300),
              ),
            ),
          ),
          if (savingPct > 0)
            Positioned(
              top: 14,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: d.primary,
                  borderRadius: BorderRadius.circular(IconRadius.pill),
                ),
                child: Text(
                  '$savingPct% off',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: d.card,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
