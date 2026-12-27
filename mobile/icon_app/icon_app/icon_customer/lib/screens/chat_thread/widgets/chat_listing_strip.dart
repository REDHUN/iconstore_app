import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';

/// Compact listing strip pinned above messages in a chat thread.
class ChatListingStrip extends StatelessWidget {
  final Map<String, dynamic> listing;

  const ChatListingStrip({super.key, required this.listing});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, 10),
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: context.colors.borderHairline),
    ),
    child: Row(
      children: [
        SizedBox(
          width: 44,
          height: 44,
          child: ListingPhoto(listing['image'] as String?),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${listing['title']}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                inr(listing['price'] as num?),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        if (listing['state'] == 'sold')
          const DarkBadge('Sold')
        else if (listing['is_inspected'] == true)
          const InspectedBadge(),
      ],
    ),
  );
}
