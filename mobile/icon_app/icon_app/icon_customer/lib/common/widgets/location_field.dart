import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../state/market_state.dart';
import 'common.dart';

/// Selected area + radius returned by the location picker.
class LocationChoice {
  final MarketPlace? place;
  final double radiusKm;
  const LocationChoice(this.place, this.radiusKm);

  /// No distance filter at all.
  static const anywhere = LocationChoice(null, MarketState.defaultRadiusKm);
}

/// Shown where a location is required on a form: a tappable row that reads like
/// a field but opens the map.
class LocationField extends StatelessWidget {
  final MarketPlace? value;
  final String? errorText;
  final VoidCallback onTap;

  const LocationField({
    super.key,
    this.value,
    this.errorText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final place = value;
    final invalid = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: LegacyColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: invalid ? IconColors.danger : IconColors.border,
              width: invalid ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              AppHaptics.tap();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Icon(
                    Icons.place_outlined,
                    size: 20,
                    color: place == null
                        ? IconColors.muted
                        : IconColors.headerGreen,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: place == null
                        ? const Text(
                            'Pick where the phone is',
                            style: TextStyle(
                              fontSize: 15,
                              color: IconColors.muted,
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                place.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (place.label.isNotEmpty)
                                Text(
                                  place.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: IconColors.muted,
                                  ),
                                ),
                            ],
                          ),
                  ),
                  const Icon(Icons.chevron_right, color: IconColors.muted),
                ],
              ),
            ),
          ),
        ),
        if (invalid)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 0, 0),
            child: Text(
              errorText!,
              style: const TextStyle(fontSize: 12, color: IconColors.danger),
            ),
          ),
      ],
    );
  }
}
