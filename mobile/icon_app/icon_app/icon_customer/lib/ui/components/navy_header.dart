import 'package:flutter/material.dart';

import '../../theme/theme.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The navy block at the top of a page, with the rounded top of the white sheet
/// drawn over its foot. Whatever comes under it, on white, is the sheet.
///
/// [child] is drawn in [InverseColors], so it asks for `textPrimary` and gets
/// white.
/// ─────────────────────────────────────────────────────────────────────────────
class NavyHeader extends StatelessWidget {
  final Widget child;

  /// Drawn behind [child] and right up to the top edge: the soft light on the
  /// product stage.
  final Widget? backdrop;

  /// Kept clear above [child], for the status bar and any bar over the page.
  final double top;

  const NavyHeader({
    super.key,
    required this.child,
    this.backdrop,
    this.top = 0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: AppMasthead.ground(colors)),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (backdrop != null) Positioned.fill(child: backdrop!),
          Padding(
            padding: EdgeInsets.only(
              top: top,
              bottom: AppMasthead.sheetOverlap,
            ),
            child: SizedBox(
              width: double.infinity,
              child: InverseColors(ground: colors.surfaceInverse, child: child),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            // One pixel into the sheet below. The header can end on a fraction
            // of a pixel, and two soft edges meeting there let a line of navy
            // through.
            bottom: -AppSize.hairline,
            height: AppMasthead.sheetOverlap + AppSize.hairline,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppMasthead.sheetR,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
