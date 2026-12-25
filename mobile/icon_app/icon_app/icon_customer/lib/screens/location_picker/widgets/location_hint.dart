import 'package:flutter/material.dart';

import '../../../core/colors/legacy_colors.dart';

/// Overlaid usage hint banner shown at the bottom of the map before picking a spot.
class LocationHint extends StatelessWidget {
  final String text;

  const LocationHint(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: LegacyColors.white.withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: LegacyColors.border),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.info_outline_rounded,
          size: 16,
          color: LegacyColors.textSecondary,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: LegacyColors.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );
}
