import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../search_filters.dart';

/// The filter sheet: one chip group per facet, a count in the header, and a
/// footer that says how many phones the current choices leave.
///
/// The sheet edits a copy and returns it. Nothing changes behind the sheet
/// while it is open: a grid rearranging itself under a sheet the shopper is
/// still reading is how you lose track of what you picked.
Future<SearchFilters?> showSearchFilterSheet(
  BuildContext context, {
  required SearchFilters filters,
  required List<Map<String, dynamic>> products,
}) {
  return showAppSheet<SearchFilters>(
    context: context,
    expand: true,
    builder: (context) => _FilterSheet(initial: filters, products: products),
  );
}

class _FilterSheet extends StatefulWidget {
  final SearchFilters initial;
  final List<Map<String, dynamic>> products;

  const _FilterSheet({required this.initial, required this.products});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late SearchFilters _draft = widget.initial;

  int get _matches => widget.products.where(_draft.admits).length;

  @override
  Widget build(BuildContext context) {
    final text = context.text;

    // A facet with nothing to choose between — every phone the same storage —
    // is not a choice, so the group is not drawn.
    final groups = [
      for (final facet in SearchFacet.values)
        if (_draft.optionsFor(facet, widget.products) case final options
            when options.length > 1)
          (facet: facet, options: options),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(
          title: 'Filters',
          activeCount: _draft.activeCount,
          onClearAll: _draft.isEmpty
              ? null
              : () => setState(() => _draft = _draft.cleared),
        ),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final group in groups) ...[
                  const SizedBox(height: AppSpacing.s16),
                  Text(group.facet.label, style: text.bodyStrong),
                  const SizedBox(height: AppSpacing.s12),
                  Wrap(
                    spacing: AppSpacing.s8,
                    runSpacing: AppSpacing.s8,
                    children: [
                      for (final option in group.options)
                        AppFilterChip(
                          label: option.value,
                          count: option.count,
                          state: _draft.isOn(group.facet, option.value)
                              ? AppChipState.selected
                              : AppChipState.unselected,
                          onTap: () => setState(() {
                            _draft = _draft.toggle(group.facet, option.value);
                          }),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.s24),
              ],
            ),
          ),
        ),
        PrimaryButton(
          label: _draft.isEmpty
              ? 'Show $_matches ${_matches == 1 ? 'phone' : 'phones'}'
              : 'Show $_matches ${_matches == 1 ? 'phone' : 'phones'} · '
                    '${_draft.activeCount} ${_draft.activeCount == 1 ? 'filter' : 'filters'}',
          // Nothing to show is not something to confirm: the shopper has to
          // take a filter off before this means anything.
          onPressed: _matches == 0
              ? null
              : () => Navigator.of(context).pop(_draft),
        ),
      ],
    );
  }
}
