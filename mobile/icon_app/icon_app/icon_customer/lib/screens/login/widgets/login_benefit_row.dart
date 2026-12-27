import 'package:flutter/material.dart';

import '../../../theme/theme.dart';

/// Single benefit line displayed inside the login value proposition card.
class LoginBenefitRow extends StatelessWidget {
  final String text;

  const LoginBenefitRow(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(Icons.check, size: 18, color: context.colors.success),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          text,
          style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
        ),
      ),
    ],
  );
}
