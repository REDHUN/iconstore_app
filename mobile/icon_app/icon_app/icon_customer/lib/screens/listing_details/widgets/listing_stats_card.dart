import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/fit_labels.dart';

/// How often an ad has been looked at, saved and answered. Only its owner sees it.
class ListingStatsCard extends StatelessWidget {
  final Map<String, dynamic> listing;

  const ListingStatsCard({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final stats = [
      ('Views', '${listing['view_count'] ?? 0}'),
      ('Saves', '${listing['favourite_count'] ?? 0}'),
      ('Contacted', '${listing['contact_count'] ?? 0}'),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final room =
            (box.maxWidth - AppListing.tileGap * 2) / 3 -
            AppListing.statPad.horizontal;
        TextScaler fit(Iterable<String> labels, TextStyle style) =>
            fitLabels(context, labels: labels, style: style, room: room);
        final label = AppListing.tileLabel(text);
        final value = AppListing.statValue(text);
        final labels = fit(stats.map((s) => s.$1), label);
        final values = fit(stats.map((s) => s.$2), value);
        return Row(
          spacing: AppListing.tileGap,
          children: [
            for (final (name, count) in stats)
              Expanded(
                child: MergeSemantics(
                  child: Container(
                    padding: AppListing.statPad,
                    decoration: BoxDecoration(
                      color: AppListing.tile(context.colors),
                      borderRadius: AppListing.tileR,
                    ),
                    child: Column(
                      children: [
                        Text(
                          count,
                          maxLines: 1,
                          textScaler: values,
                          style: value,
                        ),
                        Text(
                          name,
                          maxLines: 1,
                          textScaler: labels,
                          style: label,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
