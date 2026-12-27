import 'package:flutter/material.dart';

import '../../../common/widgets/brand_logo.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_pressable.dart';
import 'repair_card.dart';

/// A brand to choose: its logo over its name.
class RepairBrandCard extends StatelessWidget {
  final Map<String, dynamic> brand;
  final TextScaler words;
  final ValueChanged<Map<String, dynamic>> onTap;

  const RepairBrandCard({
    super.key,
    required this.brand,
    required this.words,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: () => onTap(brand),
    semanticLabel: '${brand['name']}',
    child: RepairCard(
      radius: AppRepair.flowCardR,
      padding: const EdgeInsets.fromLTRB(
        AppRepair.brandBigSide,
        AppRepair.brandBigTop,
        AppRepair.brandBigSide,
        AppRepair.brandBigFoot,
      ),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: BrandLogo(
                brand,
                area: AppRepair.brandBigLogo,
                most: AppRepair.brandBigMost,
                height: AppRepair.brandBigFile,
              ),
            ),
          ),
          Text(
            '${brand['name']}',
            maxLines: 1,
            textScaler: words,
            style: AppRepair.cardName(context.text),
          ),
        ],
      ),
    ),
  );
}
