import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Key hardware specifications: four highlights, then everything else behind
/// an expander.
///
/// The four a buyer actually compares — screen, chip, camera, battery — are
/// promoted into a two-column grid with a glyph each; the rest stays behind
/// "All specifications". The old card listed every key the backend sent as an
/// equal row, so the screen size and the SIM slot carried the same weight and
/// the page grew by whatever the catalogue happened to fill in.
/// ─────────────────────────────────────────────────────────────────────────────
class ProductSpecsCard extends StatefulWidget {
  final Map specs;

  const ProductSpecsCard({super.key, required this.specs});

  /// Keys promoted to the grid, in the order they are shown. Matched on a
  /// substring so `display`, `display_size` and `main_display` all land.
  static const highlights = ['display', 'processor', 'camera', 'battery'];

  @override
  State<ProductSpecsCard> createState() => _ProductSpecsCardState();
}

class _ProductSpecsCardState extends State<ProductSpecsCard> {
  bool _expanded = false;

  /// Spec keys that are acronyms, so sentence-casing them would be wrong.
  /// Capitalising the first letter of every backend key turned `os` into
  /// "Os" on the product page.
  static const _acronyms = {
    'os',
    'ram',
    'rom',
    'cpu',
    'gpu',
    'soc',
    'nfc',
    'sim',
    'ip',
    'lcd',
    'oled',
    'hdr',
    'usb',
    'otg',
    'gps',
    'mah',
  };

  static const _icons = <String, IconData>{
    'display': Icons.smartphone_rounded,
    'screen': Icons.smartphone_rounded,
    'processor': Icons.memory_rounded,
    'chipset': Icons.memory_rounded,
    'cpu': Icons.memory_rounded,
    'camera': Icons.photo_camera_outlined,
    'battery': Icons.battery_full_rounded,
    'ram': Icons.developer_board_rounded,
    'storage': Icons.sd_storage_outlined,
    'os': Icons.settings_outlined,
    'network': Icons.network_cell_rounded,
    'sim': Icons.sim_card_outlined,
  };

  static IconData _iconFor(String key) {
    final k = key.toLowerCase();
    for (final entry in _icons.entries) {
      if (k.contains(entry.key)) return entry.value;
    }
    return Icons.info_outline_rounded;
  }

  String _label(String key) {
    final trimmed = key.replaceAll('_', ' ').trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed
        .split(' ')
        .map(
          (word) => _acronyms.contains(word.toLowerCase())
              ? word.toUpperCase()
              : word,
        )
        .join(' ')
        .replaceFirstMapped(RegExp(r'^[a-z]'), (m) => m[0]!.toUpperCase());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final rows = widget.specs.entries
        .where((e) => e.value != null && e.value != false)
        .toList();
    if (rows.isEmpty) return const SizedBox.shrink();

    // Promote the comparison specs, keeping the declared order; the rest fall
    // through to the expander in the order the backend sent them.
    final promoted = <MapEntry>[];
    for (final want in ProductSpecsCard.highlights) {
      final hit = rows.where((e) => '${e.key}'.toLowerCase().contains(want));
      if (hit.isNotEmpty) promoted.add(hit.first);
    }
    final rest = rows.where((e) => !promoted.contains(e)).toList();

    Widget cell(MapEntry e) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          _iconFor('${e.key}'),
          size: AppSize.icon,
          color: colors.textSecondary,
        ),
        const SizedBox(width: AppSpacing.s8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _label('${e.key}'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.caption,
              ),
              Text('${e.value}', style: text.bodyStrong),
            ],
          ),
        ),
      ],
    );

    final grid = <Widget>[];
    for (var i = 0; i < promoted.length; i += 2) {
      final second = i + 1 < promoted.length ? promoted[i + 1] : null;
      grid.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: cell(promoted[i])),
            const SizedBox(width: AppSpacing.s12),
            // An odd final item keeps its column rather than stretching
            // across both, so the grid stays a grid.
            Expanded(
              child: second == null ? const SizedBox.shrink() : cell(second),
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding: EdgeInsets.zero,
      radius: AppRadius.panel,
      child: Column(
        children: [
          if (grid.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Eyebrow('Highlights'),
                  const SizedBox(height: AppSpacing.s12),
                  for (var i = 0; i < grid.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.s16),
                    grid[i],
                  ],
                ],
              ),
            ),
          if (rest.isNotEmpty) ...[
            if (grid.isNotEmpty)
              Divider(height: AppSize.hairline, color: colors.borderHairline),
            AppPressable(
              onTap: () => setState(() => _expanded = !_expanded),
              semanticLabel: 'All specifications',
              isButton: true,
              child: Semantics(
                expanded: _expanded,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s16,
                    vertical: AppSpacing.s16,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('All specifications', style: text.label),
                      ),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: AppMotion.press,
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: AppSize.iconLg,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16,
                  0,
                  AppSpacing.s16,
                  AppSpacing.s4,
                ),
                child: Column(
                  children: [
                    for (final e in rest)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_label('${e.key}'), style: text.bodySmall),
                            const SizedBox(width: AppSpacing.s16),
                            Expanded(
                              child: Text(
                                '${e.value}',
                                textAlign: TextAlign.right,
                                style: text.bodyStrong,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
