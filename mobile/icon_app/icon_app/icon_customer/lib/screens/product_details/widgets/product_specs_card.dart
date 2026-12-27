import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Key hardware specifications: four highlights, then everything behind an
/// expander.
///
/// The four a buyer actually compares — screen, chip, camera, battery — are
/// promoted into a two-column grid of tiles. "All specifications" opens in
/// place and lists every one of them, the four included, in the catalogue's own
/// words: a tile splits a value to be read at a glance, and the list is where
/// it is whole.
/// ─────────────────────────────────────────────────────────────────────────────
class ProductSpecsCard extends StatefulWidget {
  final Map specs;

  const ProductSpecsCard({super.key, required this.specs});

  /// Keys promoted to the grid, in the order they are shown. Matched on a
  /// substring so `display`, `display_size` and `main_display` all land.
  static const highlights = ['display', 'processor', 'camera', 'battery'];

  /// The figure in a specification, and the rest of it.
  ///
  /// `6.1" Liquid Retina LCD` is 6.1″ and Liquid Retina LCD; `12 MP + 12 MP` is
  /// 12 + 12 and megapixels. Nothing is dropped and nothing is guessed: a value
  /// in any other shape is shown as it was sent.
  static (String, String?) split(String kind, String raw) {
    final value = raw.trim();
    RegExpMatch? match(String pattern) =>
        RegExp(pattern, caseSensitive: false).firstMatch(value);
    String? rest(String? s) {
      final words = (s ?? '').trim().replaceFirst(RegExp(r'^,\s*'), '');
      return words.isEmpty ? null : words;
    }

    switch (kind) {
      case 'display':
        final m = match(
          r'''^([\d.]+)\s*(?:"|″|”|''|-?\s*inch(?:es)?)(?=\s|,|$)(.*)$''',
        );
        if (m != null) return ('${m[1]}″', rest(m[2]));
      case 'processor':
        // "A13 Bionic", where the first word is the chip. In "Snapdragon 8 Gen
        // 3" it is only the family, so that is left in one piece.
        final m = match(r'^([a-z]+\d+)\s+(.+)$');
        if (m != null) return (m[1]!, rest(m[2]));
      case 'camera':
        // Some lenses are not a whole number: "48 MP + 10.8 MP".
        const lens = r'\d+(?:\.\d+)?\s*MP';
        final m = match('^($lens(?:\\s*\\+\\s*$lens)*)(?=\\s|,|\$)(.*)\$');
        if (m != null) {
          final figures = RegExp(
            r'\d+(?:\.\d+)?',
          ).allMatches(m[1]!).map((f) => f[0]).join(' + ');
          return (figures, ['megapixels', ?rest(m[2])].join(' '));
        }
      case 'battery':
        final m = match(r'^([\d,]+)\s*mAh(?=\s|,|$)(.*)$');
        if (m != null) return (m[1]!, ['mAh', ?rest(m[2])].join(' '));
    }
    return (value, null);
  }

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

  static const _glyphs = {
    'display': AppGlyph.phone,
    'processor': AppGlyph.chip,
    'camera': AppGlyph.camera,
    'battery': AppGlyph.battery,
  };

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
    final rows = widget.specs.entries
        .where((e) => e.value != null && e.value != false && '${e.value}' != '')
        .toList();
    if (rows.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, box) =>
          _page(context, rows, (box.maxWidth - AppSpacing.grid) / 2),
    );
  }

  Widget _page(BuildContext context, List<MapEntry> rows, double width) {
    // Promote the comparison specs, keeping the declared order.
    final tiles = <Widget>[];
    for (final want in ProductSpecsCard.highlights) {
      final hit = rows.where((e) => '${e.key}'.toLowerCase().contains(want));
      if (hit.isEmpty) continue;
      final (value, detail) = ProductSpecsCard.split(
        want,
        '${hit.first.value}',
      );
      tiles.add(
        _Tile(
          glyph: _glyphs[want]!,
          label: _label('${hit.first.key}'),
          value: value,
          detail: detail,
          room: width - AppSpacing.s16 * 2,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tiles.isNotEmpty) ...[
          Semantics(
            header: true,
            child: Text('Highlights', style: context.text.sectionSmall),
          ),
          const SizedBox(height: AppSpacing.s16),
          for (var i = 0; i < tiles.length; i += 2) ...[
            if (i > 0) const SizedBox(height: AppSpacing.grid),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: tiles[i]),
                  const SizedBox(width: AppSpacing.grid),
                  // An odd final item keeps its column rather than stretching
                  // across both, so the grid stays a grid.
                  Expanded(
                    child: i + 1 < tiles.length
                        ? tiles[i + 1]
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.s12),
        ],
        _all(context, rows),
      ],
    );
  }

  Widget _all(BuildContext context, List<MapEntry> rows) {
    final colors = context.colors;
    final text = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: _expanded,
          child: AppPressable(
            onTap: () => setState(() => _expanded = !_expanded),
            semanticLabel: 'All specifications',
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
              child: Row(
                children: [
                  Expanded(
                    child: Text('All specifications', style: text.button),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: AppMotion.of(context, AppMotion.press),
                    child: const AppIcon(AppGlyph.chevronDown),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_expanded)
          for (final e in rows)
            MergeSemantics(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: colors.borderHairline,
                      width: AppSize.hairline,
                    ),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(_label('${e.key}'), style: text.bodySmall),
                    ),
                    const SizedBox(width: AppSpacing.s16),
                    Expanded(
                      flex: 3,
                      child: Text(
                        '${e.value}',
                        textAlign: TextAlign.right,
                        style: text.bodySmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final AppGlyph glyph;
  final String label;
  final String value;
  final String? detail;

  /// The width the words have.
  final double room;

  const _Tile({
    required this.glyph,
    required this.label,
    required this.value,
    required this.detail,
    required this.room,
  });

  /// How far a figure may shrink to stay on one line. Past this it wraps.
  static const _least = 0.75;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final quiet = text.caption.copyWith(color: colors.textSecondary);

    // A figure keeps to one line and gives way a little in size: "48 + 12 + 12".
    // A value that could not be split is words, and wraps like words.
    final style = detail == null ? text.cardTitle : text.sectionSmall;
    final size = style.fontSize!;
    final usual = MediaQuery.textScalerOf(context);
    var scaler = fitLabels(context, labels: [value], style: style, room: room);
    if (detail == null || scaler.scale(size) < usual.scale(size) * _least) {
      scaler = fitWords(context, labels: [value], style: style, room: room);
    }

    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: AppProduct.highlight),
        padding: const EdgeInsets.all(AppSpacing.s16),
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: AppRadius.panelR,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(glyph),
            const SizedBox(height: AppSpacing.s16),
            Text(label, style: quiet),
            Text(value, textScaler: scaler, style: style),
            if (detail != null)
              Text(
                detail!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: quiet,
              ),
          ],
        ),
      ),
    );
  }
}
