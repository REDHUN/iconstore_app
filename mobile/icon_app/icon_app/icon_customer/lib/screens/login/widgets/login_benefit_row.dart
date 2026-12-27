import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';

/// One reason to log in, with its icon.
class LoginBenefitRow extends StatelessWidget {
  final AppGlyph icon;
  final String text;

  const LoginBenefitRow(this.icon, this.text, {super.key});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: AppLogin.benefitHeight),
    child: Row(
      children: [
        LoginTile(icon),
        const SizedBox(width: AppSpacing.s12),
        Expanded(child: Text(text, style: AppLogin.benefit(context.text))),
      ],
    ),
  );
}

/// A small icon on a pale tile.
class LoginTile extends StatelessWidget {
  final AppGlyph icon;
  final double size;
  final double iconSize;
  final BorderRadius radius;

  const LoginTile(
    this.icon, {
    super.key,
    this.size = AppLogin.tile,
    this.iconSize = AppLogin.tileIcon,
    this.radius = AppLogin.tileR,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: context.market.mapCardView,
      borderRadius: radius,
    ),
    child: AppIcon(icon, size: iconSize, color: AppLogin.mark(context.colors)),
  );
}
