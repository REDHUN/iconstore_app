import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_surface.dart';
import '../../../ui/components/drawing.dart';

/// One row of "More". [value] is what is chosen there.
typedef AccountRow = ({
  AppGlyph glyph,
  String name,
  String? value,
  VoidCallback onTap,
});

/// "More": rows in one card, with a thin line between them.
class AccountMore extends StatelessWidget {
  final List<AccountRow> rows;

  const AccountMore({super.key, required this.rows});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: softCard(context, AppAccount.tileR),
    child: Column(
      children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0)
            Container(height: AppSize.hairline, color: context.market.rule),
          _Row(row),
        ],
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  final AccountRow row;

  const _Row(this.row);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final value = row.value;
    return AppPressableCard(
      onTap: row.onTap,
      semanticLabel: value == null ? row.name : '${row.name}, $value',
      child: Container(
        constraints: const BoxConstraints(minHeight: AppAccount.row),
        padding: AppAccount.rowPad,
        child: Row(
          children: [
            Container(
              width: AppAccount.rowTile,
              height: AppAccount.rowTile,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppRepair.tile(colors),
                borderRadius: AppAccount.rowTileR,
              ),
              child: AppIcon(
                row.glyph,
                size: AppAccount.rowIcon,
                color: AppSeller.mark(colors),
              ),
            ),
            const SizedBox(width: AppAccount.rowGap),
            Expanded(
              // The value goes under the name when both are long.
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppAccount.rowEnd,
                children: [
                  Text(row.name, style: AppAccount.rowName(text)),
                  if (value != null)
                    Text(value, style: AppAccount.rowValue(text)),
                ],
              ),
            ),
            const SizedBox(width: AppAccount.rowEnd),
            AppIcon(
              AppGlyph.chevronRight,
              size: AppAccount.arrow,
              color: AppAccount.rowValue(text).color,
            ),
          ],
        ),
      ),
    );
  }
}

/// A card of its own under "More", in red.
class AccountLogOut extends StatelessWidget {
  final VoidCallback onTap;

  const AccountLogOut({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final red = context.colors.danger;
    return AppPressableCard(
      onTap: onTap,
      semanticLabel: 'Log out',
      child: Container(
        constraints: const BoxConstraints(minHeight: AppAccount.out),
        decoration: softCard(context, AppAccount.tileR),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(AppGlyph.logOut, size: AppAccount.outIcon, color: red),
            const SizedBox(width: AppAccount.outGap),
            Text('Log out', style: AppAccount.outWords(context.text, red)),
          ],
        ),
      ),
    );
  }
}
