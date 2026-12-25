import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/legacy_colors.dart';

/// Dark green header card showing the selected device and a Change trigger.
class RepairDeviceBanner extends StatelessWidget {
  final Map<String, dynamic> model;
  final VoidCallback onChange;

  const RepairDeviceBanner({
    super.key,
    required this.model,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: LegacyColors.primary,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        SizedBox(
          width: 48,
          child: ImagePanel(image: model['image']?.toString(), height: 56),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your device',
                style: TextStyle(fontSize: 12, color: LegacyColors.mutedOnDark),
              ),
              const SizedBox(height: 2),
              Text(
                '${model['display_name']}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: LegacyColors.white,
                ),
              ),
            ],
          ),
        ),
        Material(
          color: LegacyColors.accent,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onChange,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Text(
                'Change',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: LegacyColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Warning banner naming any selected issues that have no fixed price for this model.
class UnpricedIssuesNotice extends StatelessWidget {
  final List<String> unpriced;

  const UnpricedIssuesNotice({super.key, required this.unpriced});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: LegacyColors.warningSoft,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: LegacyColors.warning.withValues(alpha: 0.22)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.info_outline,
            size: 18,
            color: LegacyColors.warning,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                unpriced.length == 1
                    ? 'We cannot price ${unpriced.first} for this phone yet'
                    : 'We cannot price these for this phone yet',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
              if (unpriced.length > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    unpriced.join(', '),
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: LegacyColors.textSecondary,
                    ),
                  ),
                ),
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Book the rest below, or call your nearest iCON store about it.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: LegacyColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
