import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// More phones to look at: a row of other phones in the same condition, each a
/// photo on its brand's tint, a name and a price.
///
/// The price is `price`, what the phone sells for. `new_price` in the same
/// payload is what it cost when it was new, as it is at the top of this page.
/// ─────────────────────────────────────────────────────────────────────────────
class MorePhones extends StatelessWidget {
  final List<Map<String, dynamic>> products;
  final ValueChanged<Map<String, dynamic>> onTap;

  const MorePhones({super.key, required this.products, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();
    final text = context.text;
    // Every name is given the room of the longest, so the prices stay level.
    final lines = products.fold(
      1,
      (most, p) => math.max(
        most,
        linesOf(
          context,
          displayName(p['name']),
          text.productName,
          width: AppProduct.moreCard,
          max: 2,
        ),
      ),
    );
    final name = text.productName;
    final line =
        MediaQuery.textScalerOf(context).scale(name.fontSize!) * name.height!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: AppSpacing.pageH,
          child: Semantics(
            header: true,
            child: Text('More phones to look at', style: text.sectionSmall),
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: AppSpacing.pageH,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, p) in products.indexed) ...[
                if (i > 0) const SizedBox(width: AppSpacing.grid),
                _Card(
                  product: p,
                  nameHeight: line.ceilToDouble() * lines,
                  onTap: () => onTap(p),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  final Map<String, dynamic> product;
  final double nameHeight;
  final VoidCallback onTap;

  const _Card({
    required this.product,
    required this.nameHeight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final name = displayName(product['name']);
    final soldOut = product['in_stock'] == false;
    // The options of one phone are not all one price, so this is where they
    // start.
    final from = ((product['variant_count'] ?? 1) as num) > 1 ? 'From ' : '';
    final price = '$from${inr((product['price'] ?? 0) as num)}';

    return SizedBox(
      width: AppProduct.moreCard,
      child: AppPressableCard(
        onTap: onTap,
        semanticLabel: [name, if (soldOut) 'sold out', price].join(', '),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: AppProduct.morePanel,
              child: TintedPhotoPanel(
                photo: product['image'] as String?,
                bare: product['image_is_cutout'] == true,
                tint: product['card_tint'],
                light: GlowLight.fromServer(product['glow']),
                soldOut: soldOut,
                insets: AppProduct.morePhoto,
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            SizedBox(
              height: nameHeight,
              child: Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.productName,
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(price, maxLines: 1, style: text.priceSmall),
            ),
          ],
        ),
      ),
    );
  }
}
