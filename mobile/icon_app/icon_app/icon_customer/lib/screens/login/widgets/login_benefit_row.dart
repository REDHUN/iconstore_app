import 'package:flutter/material.dart';

import '../../../core/colors/app_colors.dart';

/// Single benefit line displayed inside the login value proposition card.
class LoginBenefitRow extends StatelessWidget {
  final String text;

  const LoginBenefitRow(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(Icons.check, size: 18, color: AppColors.success),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
      ),
    ],
  );
}
