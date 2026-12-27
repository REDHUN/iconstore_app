import 'package:flutter/material.dart';

import '../../theme/theme.dart';

/// The rounded top of the white sheet, over the foot of the block above it. For
/// the [Stack] that block is drawn in.
class SheetTop extends StatelessWidget {
  /// How far it is drawn up over the header. Less than its rounding brings the
  /// first line of the sheet nearer to the edge.
  final double overlap;

  const SheetTop({super.key, this.overlap = AppMasthead.sheetOverlap});

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    // One pixel into the sheet below. The header can end on a fraction of a
    // pixel, and two soft edges meeting there let a line of it through.
    bottom: -AppSize.hairline,
    height: overlap + AppSize.hairline,
    child: _whole(
      DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.pageGround,
          borderRadius: AppMasthead.sheetR,
        ),
      ),
    ),
  );

  /// The corners keep their shape when the sheet covers less than they are high.
  Widget _whole(Widget sheet) => overlap >= AppMasthead.sheetRadius
      ? sheet
      : ClipRect(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minHeight: AppMasthead.sheetRadius,
            maxHeight: AppMasthead.sheetRadius,
            child: sheet,
          ),
        );
}
