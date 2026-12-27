import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../theme/theme.dart';

/// Who is selling: the name, and how long and how much they have sold here. It
/// opens nothing.
class ListingSellerCard extends StatelessWidget {
  final Map<String, dynamic> listing;

  const ListingSellerCard({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final seller = (listing['seller'] as Map?) ?? const {};
    final name = '${seller['name'] ?? 'Seller'}'.trim();
    final active = seller['active_listings'] ?? 0;
    return MergeSemantics(
      child: Container(
        padding: AppListing.sellerPad,
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: AppListing.sellerR,
          boxShadow: context.market.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: AppListing.sellerCircle,
              height: AppListing.sellerCircle,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.market.fill,
                shape: BoxShape.circle,
              ),
              child: ExcludeSemantics(
                child: Text(
                  name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                  textScaler: TextScaler.noScaling,
                  style: AppListing.sellerLetter(text, context.market.onFill),
                ),
              ),
            ),
            const SizedBox(width: AppListing.sellerGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    listing['is_mine'] == true ? 'You' : name,
                    style: AppListing.tileValue(text),
                  ),
                  const SizedBox(height: AppListing.sellerLineTop),
                  Text(
                    'On iCON since ${monthYear(seller['member_since'] as String?)} · $active active ${active == 1 ? 'ad' : 'ads'}',
                    style: AppListing.tileLabel(text),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
