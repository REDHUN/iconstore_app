import 'package:flutter/material.dart';

import '../../../core/design.dart';

/// Empty-state prompt shown in place of the deals grid when a brand filter has no deals.
class NoDealsBanner extends StatelessWidget {
  final String? brand;
  final VoidCallback? onSeeAll;

  const NoDealsBanner({super.key, this.brand, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        IconSpace.screen,
        IconSpace.sm,
        IconSpace.screen,
        0,
      ),
      child: Column(
        children: [
          Text(
            brand == null
                ? 'No phones in the store yet.'
                : 'No $brand deals today, but there may be more in the full catalogue.',
            textAlign: TextAlign.center,
            style: context.iconType.caption,
          ),
          if (onSeeAll != null) ...[
            const SizedBox(height: IconSpace.xs),
            TextButton(
              onPressed: onSeeAll,
              child: Text('See all $brand phones'),
            ),
          ],
        ],
      ),
    );
  }
}
