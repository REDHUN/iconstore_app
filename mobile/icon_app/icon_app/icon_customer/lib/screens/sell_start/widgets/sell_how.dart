import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/drawing.dart';
import '../../../ui/components/fit_labels.dart';
import '../../repair_landing/widgets/repair_card.dart';

/// "How it works": what happens after somebody has chosen a phone, before they
/// have agreed to anything.
class SellHow extends StatelessWidget {
  const SellHow({super.key});

  static const _steps = [
    ('Instant quote', 'Price in under a minute'),
    ('Free pickup', 'At your door, on your slot'),
    ('Paid by UPI', 'On the spot, at pickup'),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final name = AppSell.howName(context.text);
      final scaler = MediaQuery.textScalerOf(context);
      final room =
          (box.maxWidth - AppSell.howPad.horizontal) / _steps.length -
          AppSell.howSide * 2;
      final side = _steps.every(
        (step) => labelWidth(context, step.$1, name, scaler) <= room,
      );
      if (!side) return _under(context);
      return RepairCard(
        radius: AppSell.cardR,
        padding: AppSell.howPad,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, step) in _steps.indexed)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSell.howSide,
                  ),
                  child: MergeSemantics(
                    child: Column(
                      children: [
                        _picture(i),
                        const SizedBox(height: AppSell.howNameTop),
                        Text(step.$1, textAlign: TextAlign.center, style: name),
                        SizedBox(
                          // Two lines of about the same length.
                          width: evenWidth(
                            context,
                            step.$2,
                            AppSell.howText(context.text),
                            width: room,
                          ).ceilToDouble(),
                          child: Text(
                            step.$2,
                            textAlign: TextAlign.center,
                            style: AppSell.howText(context.text),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _under(BuildContext context) => RepairCard(
    radius: AppSell.cardR,
    padding: AppSell.howRowPad,
    child: Column(
      spacing: AppSell.howRowGap,
      children: [
        for (final (i, step) in _steps.indexed)
          MergeSemantics(
            child: Row(
              children: [
                _picture(i),
                const SizedBox(width: AppSell.howWordsGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(step.$1, style: AppSell.howName(context.text)),
                      Text(step.$2, style: AppSell.howText(context.text)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _picture(int i) {
    final (asset, height) = AppSell.howPictures[i];
    return SizedBox.square(
      dimension: AppSell.howBox,
      child: OverflowBox(
        maxWidth: double.infinity,
        maxHeight: double.infinity,
        child: Drawing(asset, height: height),
      ),
    );
  }
}
