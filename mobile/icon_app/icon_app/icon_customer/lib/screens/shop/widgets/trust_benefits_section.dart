import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../core/design.dart';
import '../models/home_layout_model.dart';

/// Genuine iCON Store trust and service benefits strip.
class TrustBenefitsSection extends StatelessWidget {
  final HomeSectionModel section;

  const TrustBenefitsSection({super.key, required this.section});

  @override
  Widget build(BuildContext context) {
    final mapped = <Map<String, dynamic>>[
      for (final item in section.items)
        {
          'icon': item['icon_name'] ?? item['icon'] ?? 'warranty',
          'label': item['title'] ?? item['label'] ?? '',
        },
    ].where((e) => '${e['label']}'.trim().isNotEmpty).toList();

    if (mapped.isEmpty) return const SizedBox.shrink();

    final hPad = section.config.paddingHorizontal;
    if (hPad == IconSpace.screen) {
      return IconTrustIndicator(items: mapped);
    }
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: hPad - IconSpace.screen),
      child: IconTrustIndicator(items: mapped),
    );
  }
}
