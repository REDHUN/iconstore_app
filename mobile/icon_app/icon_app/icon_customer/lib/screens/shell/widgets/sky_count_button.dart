import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';

/// A round white button like Back, at the other end of the row, with a small
/// orange number on it: the chats that wait for an answer, the phones in the bag.
class SkyCountButton extends StatelessWidget {
  final AppGlyph glyph;
  final int count;

  /// All of it, for a screen reader.
  final String label;
  final VoidCallback onTap;

  /// It stands on the page itself and not on a sky.
  final bool onPage;

  const SkyCountButton({
    super.key,
    required this.glyph,
    required this.count,
    required this.label,
    required this.onTap,
    this.onPage = false,
  });

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: () {
      AppHaptics.tap();
      onTap();
    },
    semanticLabel: label,
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: AppSeller.chats,
            height: AppSeller.chats,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: onPage ? context.colors.surface : AppRepair.backGround,
              shape: BoxShape.circle,
              boxShadow: onPage ? context.market.chipShadow : null,
            ),
            child: AppIcon(
              glyph,
              size: AppSeller.chatsIcon,
              color: AppMarket.ink(context.text),
            ),
          ),
          if (count > 0)
            Positioned(
              left: AppSeller.badgeAt.dx,
              top: AppSeller.badgeAt.dy,
              child: Container(
                constraints: const BoxConstraints(
                  minWidth: AppSeller.badgeSize,
                  minHeight: AppSeller.badgeSize,
                ),
                padding: AppSeller.badgePad,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppSeller.badge(context.colors),
                  borderRadius: AppRadius.chipR,
                ),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: AppSeller.badgeMostText,
                  child: Text(
                    count > 99 ? '99+' : '$count',
                    style: AppSeller.badgeNumber(
                      context.text,
                      AppSeller.badgeWords(context.colors, context.text),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
