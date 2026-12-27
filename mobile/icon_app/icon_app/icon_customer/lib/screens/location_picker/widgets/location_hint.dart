import 'package:flutter/material.dart';

import '../../../theme/theme.dart';

/// Overlaid usage hint banner shown at the bottom of the map before picking a spot.
class LocationHint extends StatelessWidget {
  final String text;

  const LocationHint(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: context.colors.surface.withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: context.colors.borderHairline),
    ),
    child: Row(
      children: [
        Icon(
          Icons.info_outline_rounded,
          size: 16,
          color: context.colors.textSecondary,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: context.colors.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );
}
