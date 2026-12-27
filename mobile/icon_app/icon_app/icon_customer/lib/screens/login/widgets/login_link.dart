import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';

/// A button that is only words, in the middle: "Change number", "Staff login".
class LoginLink extends StatelessWidget {
  final String label;
  final TextStyle style;
  final AppGlyph? icon;

  /// Null while the page waits for the server.
  final VoidCallback? onPressed;

  const LoginLink(
    this.label, {
    super.key,
    required this.style,
    this.icon,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final color = onPressed == null
        ? context.colors.textDisabled
        : style.color!;
    return Center(
      heightFactor: 1,
      child: AppPressable(
        onTap: onPressed,
        semanticLabel: label,
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon case final icon?) ...[
                  AppIcon(icon, size: AppSize.iconSm, color: color),
                  const SizedBox(width: AppSpacing.s8),
                ],
                Flexible(
                  child: Text(label, style: style.copyWith(color: color)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
