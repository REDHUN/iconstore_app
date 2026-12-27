import 'package:flutter/material.dart';

import '../../../common/widgets/marketplace_widgets.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';

/// The price, how long the ad has been there, the name and the place.
class ListingSummary extends StatelessWidget {
  final Map<String, dynamic> listing;

  const ListingSummary({super.key, required this.listing});

  /// The long form of the place, or the town, and how far it is.
  static String placeOf(Map<String, dynamic> listing) {
    String words(Object? value) => '${value ?? ''}'.trim();
    final label = words(listing['place_label']);
    final place = label.isEmpty ? words(listing['city']) : label;
    return place.isEmpty
        ? ''
        : '$place${marketplaceDistanceText(listing['distance_km']) ?? ''}';
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final posted = timeAgo(listing['published_at'] as String?).toLowerCase();
    final place = placeOf(listing);
    final placeStyle = AppListing.place(text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The time goes under the price where there is no room beside it.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppListing.postedGap,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                inr(listing['price'] as num?),
                maxLines: 1,
                style: AppListing.price(text),
              ),
            ),
            if (posted.isNotEmpty)
              Text('Posted $posted', style: AppListing.posted(text)),
          ],
        ),
        const SizedBox(height: AppListing.titleTop),
        Semantics(
          header: true,
          child: Text('${listing['title']}', style: AppListing.title(text)),
        ),
        if (place.isNotEmpty) ...[
          const SizedBox(height: AppListing.placeTop),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: AppMarket.line(
                  placeStyle,
                  MediaQuery.textScalerOf(context),
                ),
                child: AppIcon(
                  AppGlyph.pin,
                  size: AppListing.placeIcon,
                  color: context.market.orange,
                ),
              ),
              const SizedBox(width: AppListing.placeGap),
              Expanded(child: Text(place, style: placeStyle)),
            ],
          ),
        ],
      ],
    );
  }
}

/// "Details", "Description".
class ListingHeading extends StatelessWidget {
  final String words;

  const ListingHeading(this.words, {super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(words, style: AppListing.heading(context.text)),
  );
}
