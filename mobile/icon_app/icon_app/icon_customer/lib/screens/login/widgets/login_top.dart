import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../onboarding/widgets/onboarding_picture.dart';

/// The boy with his phone, the shield, the star and the round light behind them,
/// and once the code has been sent a message beside the phone.
class LoginPictures extends StatelessWidget {
  final LoginLayout at;
  final bool sent;

  /// Whether the small things float: somebody is looking.
  final bool playing;

  const LoginPictures({
    super.key,
    required this.at,
    required this.sent,
    required this.playing,
  });

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Stack(
      children: [
        Positioned.fromRect(
          rect: at.place(AppLogin.light),
          child: const DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppLogin.lightFill,
            ),
          ),
        ),
        for (final (i, part) in AppLogin.pictures.indexed) _picture(i, part),
        if (sent)
          Positioned.fromRect(
            rect: at.place(AppLogin.bubble),
            child: const FittedBox(child: _Message()),
          ),
      ],
    ),
  );

  Widget _picture(int i, WelcomePart part) {
    final place = at.place(part.place);
    final picture = OnboardingPicture(part: part, width: place.width);
    return Positioned.fromRect(
      rect: place,
      child: Builder(
        builder: (context) => switch (part.float) {
          final time? when !AppMotion.reduced(context) => OnboardingFloat(
            time: time,
            from: AppWelcome.floatFrom[i],
            reach: AppWelcome.floatReach * at.scale,
            playing: playing,
            child: picture,
          ),
          _ => picture,
        },
      ),
    );
  }
}

/// The message with the code: six dots. It grows out of its corner, once.
class _Message extends StatelessWidget {
  const _Message();

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(begin: 0, end: 1),
    duration: AppMotion.of(context, AppMotion.sheetIn),
    curve: AppMotion.curve,
    builder: (_, way, child) => Opacity(
      opacity: way,
      child: Transform.scale(
        scale: AppLogin.bubbleFrom + (1 - AppLogin.bubbleFrom) * way,
        alignment: Alignment.topRight,
        child: child,
      ),
    ),
    child: Container(
      width: AppLogin.bubble.width,
      height: AppLogin.bubble.height,
      decoration: BoxDecoration(
        color: AppLogin.bubbleFill,
        borderRadius: AppLogin.bubbleR,
        boxShadow: AppLogin.bubbleShadow,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: AppLogin.bubbleGap,
        children: [
          for (final color in AppLogin.bubbleDots)
            Container(
              width: AppLogin.bubbleDot,
              height: AppLogin.bubbleDot,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
        ],
      ),
    ),
  );
}

/// The logo in the middle, and Close where the page can be closed.
class LoginBar extends StatelessWidget {
  final VoidCallback? onClose;

  const LoginBar({super.key, this.onClose});

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      if (onClose case final close?)
        Positioned(
          // The circle is smaller than what can be tapped.
          left: AppLogin.closeSide - (AppSize.minTap - AppSize.iconCircle) / 2,
          child: AppPressable(
            onTap: close,
            semanticLabel: 'Close',
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Container(
                width: AppSize.iconCircle,
                height: AppSize.iconCircle,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppLogin.closeGround,
                  shape: BoxShape.circle,
                ),
                child: const AppIcon(
                  AppGlyph.close,
                  size: AppLogin.closeIcon,
                  color: AppLogin.ink,
                ),
              ),
            ),
          ),
        ),
      Image.asset(
        'assets/branding/icon_logo.png',
        height: AppLogin.logoHeight,
        filterQuality: FilterQuality.medium,
        color: AppLogin.ink,
        semanticLabel: 'iCON',
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    ],
  );
}
