import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_pressable.dart';

/// "Continue with Google": white, with Google's own G in its own colours, which
/// no theme may change.
class GoogleButton extends StatelessWidget {
  final bool busy;

  /// Null while the page waits.
  final VoidCallback? onPressed;

  const GoogleButton({super.key, this.busy = false, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final label = busy ? 'Opening Google…' : 'Continue with Google';
    final style = AppLogin.google(context.text);
    return AppPressable(
      onTap: onPressed,
      semanticLabel: label,
      child: Container(
        height: AppLogin.control,
        padding: const EdgeInsets.symmetric(horizontal: AppLogin.fieldSide),
        alignment: Alignment.center,
        decoration: AppLogin.box(context.colors, open: false),
        // Smaller rather than cut at a large text size.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                'assets/branding/google_g.svg',
                width: AppLogin.googleMark,
                height: AppLogin.googleMark,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: AppSpacing.s12),
              Text(
                label,
                style: onPressed == null
                    ? style.copyWith(color: context.colors.textDisabled)
                    : style,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
