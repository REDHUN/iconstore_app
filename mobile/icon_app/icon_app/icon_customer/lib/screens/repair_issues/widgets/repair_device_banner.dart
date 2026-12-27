import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../theme/theme.dart';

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
      color: context.colors.mainBlock,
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
              Text(
                'Your device',
                style: TextStyle(
                  fontSize: 12,
                  color: context.colors.textOnInverseMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${model['display_name']}',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: context.colors.textOnInverse,
                ),
              ),
            ],
          ),
        ),
        Material(
          color: context.colors.accent,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onChange,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Text(
                'Change',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.colors.inkOn(context.colors.accent),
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
      color: context.colors.warningWash,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: context.colors.warning.withValues(alpha: 0.22)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            Icons.info_outline,
            size: 18,
            color: context.colors.warning,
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
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: context.colors.textSecondary,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Book the rest below, or call your nearest iCON store about it.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: context.colors.textSecondary,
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
