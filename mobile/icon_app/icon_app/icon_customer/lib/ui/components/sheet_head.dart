import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_glyph.dart';
import 'app_pressable.dart';

/// The name of a sheet, with a round Close button at its end.
class SheetHead extends StatelessWidget {
  final String title;

  const SheetHead(this.title, {super.key});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(title, style: AppMarket.sheetTitle(context.text)),
        ),
      ),
      Transform.translate(
        offset: const Offset(AppChat.closeOut, 0),
        child: AppPressable(
          onTap: () => Navigator.pop(context),
          semanticLabel: 'Close',
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              width: AppChat.close,
              height: AppChat.close,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppChat.pale(context.colors),
                shape: BoxShape.circle,
              ),
              child: AppIcon(
                AppGlyph.close,
                size: AppChat.closeIcon,
                color: AppMarket.ink(context.text),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
