import 'package:flutter/material.dart';

import '../../../theme/theme.dart';

/// Dark green hero banner introducing iCON doorstep & in-store phone repair.
class RepairHero extends StatelessWidget {
  const RepairHero({super.key});

  Widget _usp(BuildContext context, IconData icon, String text) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: context.colors.actionPrimaryPressed,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18,
            color: context.colors.markOn(context.colors.mainBlock),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: TextStyle(
              color: context.colors.textOnInverse,
              fontSize: 11.5,
              height: 1.3,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
    decoration: BoxDecoration(
      color: context.colors.mainBlock,
      borderRadius: BorderRadius.circular(26),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.accent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'ICON REPAIR',
                      style: TextStyle(
                        color: context.colors.markOn(context.colors.mainBlock),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Phone repair at\nyour doorstep',
                    style: TextStyle(
                      color: context.colors.textOnInverse,
                      fontSize: 28,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Most repairs are done in 40–60 minutes,\nright in front of you.',
                    style: TextStyle(
                      color: context.colors.textOnInverseMuted,
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: context.colors.accent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.build_outlined,
                color: context.colors.mainOn(context.colors.accent),
                size: 28,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _usp(
                context,
                Icons.verified_user_outlined,
                'Original\n(OEM) parts',
              ),
              const SizedBox(width: 8),
              _usp(
                context,
                Icons.event_available_outlined,
                'Up to 6-\nmonth warranty',
              ),
              const SizedBox(width: 8),
              _usp(
                context,
                Icons.credit_card_outlined,
                'Pay after\nthe repair',
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
