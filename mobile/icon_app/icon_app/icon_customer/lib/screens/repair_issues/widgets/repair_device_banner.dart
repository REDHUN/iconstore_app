import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../repair_landing/widgets/repair_card.dart';
import '../../repair_landing/widgets/repair_phone_photo.dart';

/// The phone that is repaired, with "Change".
class RepairDeviceBanner extends StatelessWidget {
  final Map<String, dynamic> model;
  final VoidCallback onChange;

  const RepairDeviceBanner({
    super.key,
    required this.model,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onChange,
    semanticLabel: 'Change your device: ${model['display_name']}',
    child: RepairCard(
      radius: AppRepair.flowCardR,
      padding: AppRepair.devicePad,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: AppRepair.device - AppRepair.devicePad.vertical,
        ),
        child: Row(
          children: [
            SizedBox.fromSize(
              size: AppRepair.devicePhoto,
              child: RepairPhonePhoto(model['image']?.toString()),
            ),
            const SizedBox(width: AppRepair.deviceGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your device', style: AppRepair.small(context.text)),
                  Text(
                    '${model['display_name']}',
                    style: AppRepair.deviceName(context.text),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Text(
              'Change',
              style: AppRepair.changeWords(
                context.text,
                AppRepair.change(context.colors),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// What is promised with every repair, in full.
class RepairPromises extends StatelessWidget {
  const RepairPromises({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: AppRepair.promises(context.colors),
      borderRadius: AppRepair.flowCardR,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppRepair.promisePad),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _promise(
                context,
                AppGlyph.shield,
                'Up to 6 Months Warranty',
                'On every repair, every part tier',
              ),
            ),
            SizedBox(
              width: AppSize.hairline,
              child: ColoredBox(color: AppRepair.promiseLine(context.colors)),
            ),
            Expanded(
              child: _promise(
                context,
                AppGlyph.award,
                '100% Certified Parts',
                'Pay only after the repair',
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _promise(
    BuildContext context,
    AppGlyph glyph,
    String title,
    String words,
  ) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppRepair.promisePad),
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppRepair.promiseTile,
            height: AppRepair.promiseTile,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: AppRepair.promiseTileR,
            ),
            child: AppIcon(
              glyph,
              size: AppRepair.promiseIcon,
              color: AppRepair.stepNumber(context.colors),
            ),
          ),
          const SizedBox(height: AppRepair.promiseTitleTop),
          Text(title, style: AppRepair.promiseTitle(context.text)),
          Text(words, style: AppRepair.promiseText(context.text)),
        ],
      ),
    ),
  );
}
