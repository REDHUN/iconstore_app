import 'package:flutter/material.dart';

import '../../../core/colors/app_colors.dart';
import '../../../core/design.dart';

/// Key hardware specifications.
///
/// The four a buyer actually compares — screen, chip, camera, battery — are
/// promoted into a two-column grid with an icon each; everything else stays
/// behind "All specifications". The old card listed every key the backend
/// sent as an equal row, so the screen size and the SIM slot carried the same
/// weight and the page grew by whatever the catalogue happened to fill in.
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
    final d = IconDesign.of(context);
    final rows = widget.specs.entries
        .where((e) => e.value != null && e.value != false)
        .toList();
    if (rows.isEmpty) return const SizedBox.shrink();

    // Promote the comparison specs, keeping the declared order; the rest
    // fall through to the expander in the order the backend sent them.
    final promoted = <MapEntry>[];
    for (final want in ProductSpecsCard.highlights) {
      final hit = rows.where(
        (e) => '${e.key}'.toLowerCase().contains(want),
      );
      if (hit.isNotEmpty) promoted.add(hit.first);
    }
    final rest = rows.where((e) => !promoted.contains(e)).toList();

    Widget cell(MapEntry e) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: d.imageBackground,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(_iconFor('${e.key}'), size: 16, color: d.textPrimary),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _label('${e.key}'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.25,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                '${e.value}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                  color: AppColors.textPrimary,
                ),
              ),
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
            const SizedBox(width: 12),
            Expanded(
              child: second == null ? const SizedBox.shrink() : cell(second),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: d.card,
        borderRadius: BorderRadius.circular(IconRadius.xxl),
        border: Border.all(color: d.border),
      ),
      child: Column(
        children: [
          if (grid.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: Column(
                children: [
                  for (var i = 0; i < grid.length; i++) ...[
                    if (i > 0) const SizedBox(height: 14),
                    grid[i],
                  ],
                ],
              ),
            ),
          if (rest.isNotEmpty) ...[
            if (grid.isNotEmpty) Divider(height: 1, color: d.border),
            InkWell(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(grid.isEmpty ? IconRadius.xxl : 0),
                bottom: Radius.circular(_expanded ? 0 : IconRadius.xxl),
              ),
              onTap: () => setState(() => _expanded = !_expanded),
              child: Semantics(
                button: true,
                expanded: _expanded,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'All specifications',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 160),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: d.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: Column(
                  children: [
                    for (final e in rest)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _label('${e.key}'),
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.3,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                '${e.value}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  height: 1.3,
                                  color: AppColors.textPrimary,
                                ),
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
