import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The phone being sold, kept in view while its storage is chosen.
///
/// Small and horizontal rather than a tall hero: this is a reminder of a
/// decision already taken, and the decision still to take is the list under
/// it. "Change model" is here rather than only in the back arrow, because a
/// seller who picked the wrong phone should not have to guess that going back
/// is how they fix it.
/// ─────────────────────────────────────────────────────────────────────────────
class SellVariantHeader extends StatelessWidget {
  final Map<String, dynamic> model;
  final VoidCallback? onChange;

  const SellVariantHeader({super.key, required this.model, this.onChange});

  @override
  Widget build(BuildContext context) {
    final text = context.text;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s12),
      radius: AppRadius.panel,
      child: Row(
        children: [
          SizedBox(
            width: AppSize.swatch * 2,
            child: AppImagePanel(
              url: model['image']?.toString(),
              radius: AppRadius.small,
              emptyLabel: '',
            ),
          ),
          const SizedBox(width: AppSpacing.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Selling', style: text.bodySmall),
                Text(
                  '${model['display_name']}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall,
                ),
                if (onChange != null) ...[
                  const SizedBox(height: AppSpacing.s4),
                  TextAction(label: 'Change model', onPressed: onChange),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One storage option, with what it can fetch.
class SellVariantTile extends StatelessWidget {
  final Map<String, dynamic> variant;
  final bool selected;
  final VoidCallback onTap;

  const SellVariantTile({
    super.key,
    required this.variant,
    required this.onTap,
    this.selected = false,
  });

  /// The storage this option names, for the button that continues with it.
  static String labelOf(Map<String, dynamic> variant) {
    final storage = '${variant['storage'] ?? ''}'.trim();
    if (storage.isNotEmpty && storage != 'false') return storage;
    return '${variant['name'] ?? ''}'.trim();
  }

  @override
  Widget build(BuildContext context) {
    final ram = '${variant['ram'] ?? ''}'.trim();
    final max = (variant['max_price'] as num?) ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: RadioCard(
        title: labelOf(variant),
        subtitle: ram.isEmpty || ram == 'false' ? null : '$ram RAM',
        trailingCaption: 'Get up to',
        trailing: inr(max),
        selected: selected,
        onTap: onTap,
      ),
    );
  }
}
