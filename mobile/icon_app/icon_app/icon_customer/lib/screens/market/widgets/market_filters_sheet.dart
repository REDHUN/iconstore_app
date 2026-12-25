import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../core/colors/legacy_colors.dart';
import '../market_view_model.dart';

/// Result returned when applying the Marketplace filters bottom sheet.
typedef MarketFilterSelection = ({
  String sort,
  int? brandId,
  String? condition,
  String? storage,
  bool inspectedOnly,
  bool hasBill,
  bool hasBox,
  int? minPrice,
  int? maxPrice,
});

const List<String> _kStorageOptions = [
  '64 GB',
  '128 GB',
  '256 GB',
  '512 GB',
  '1 TB',
];

const List<({String label, int? min, int? max})> _kPricePresets = [
  (label: 'Under ₹10k', min: null, max: 10000),
  (label: '₹10k–₹25k', min: 10000, max: 25000),
  (label: '₹25k–₹50k', min: 25000, max: 50000),
  (label: '₹50k+', min: 50000, max: null),
];

/// Opens the Marketplace filters modal sheet and returns chosen values on Apply.
Future<MarketFilterSelection?> showMarketFiltersSheet(
  BuildContext context, {
  required String initialSort,
  required int? initialBrandId,
  required String? initialCondition,
  required String? initialStorage,
  required bool initialInspectedOnly,
  required bool initialHasBill,
  required bool initialHasBox,
  required int? initialMinPrice,
  required int? initialMaxPrice,
  required List<dynamic> brands,
  required bool hasLocation,
  required String scopeLabel,
}) async {
  final minPriceController = TextEditingController(
    text: initialMinPrice?.toString() ?? '',
  );
  final maxPriceController = TextEditingController(
    text: initialMaxPrice?.toString() ?? '',
  );
  var sort = initialSort;
  int? brandId = initialBrandId;
  String? condition = initialCondition;
  String? storage = initialStorage;
  var inspected = initialInspectedOnly;
  var hasBill = initialHasBill;
  var hasBox = initialHasBox;

  final sortEntries = <MapEntry<String, String>>[
    ...BrowseListingsViewModel.baseSorts.entries,
    if (hasLocation) ...BrowseListingsViewModel.nearestSort.entries,
  ];

  int? parseDigits(String raw) =>
      int.tryParse(raw.replaceAll(RegExp(r'\D'), ''));

  final apply = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: LegacyColors.white,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (c) => StatefulBuilder(
      builder: (c, setModalState) {
        final currentMin = parseDigits(minPriceController.text);
        final currentMax = parseDigits(maxPriceController.text);

        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              0,
              20,
              16 + MediaQuery.viewInsetsOf(c).bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Filters',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const GroupLabel('Sort by'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final e in sortEntries)
                        Pill(
                          e.value,
                          selected: sort == e.key,
                          onTap: () => setModalState(() => sort = e.key),
                        ),
                    ],
                  ),
                  if (brands.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const GroupLabel('Brand'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Pill(
                          'Any',
                          selected: brandId == null,
                          onTap: () => setModalState(() => brandId = null),
                        ),
                        for (final b in brands)
                          if (b is Map && b['id'] is int)
                            Pill(
                              '${b['name']}',
                              selected: brandId == b['id'],
                              onTap: () => setModalState(
                                () => brandId = brandId == b['id']
                                    ? null
                                    : b['id'] as int,
                              ),
                            ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  const GroupLabel('Condition'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Pill(
                        'Any',
                        selected: condition == null,
                        onTap: () => setModalState(() => condition = null),
                      ),
                      for (final e in kMarketplaceConditions.entries)
                        Pill(
                          e.value.$1,
                          selected: condition == e.key,
                          onTap: () => setModalState(() => condition = e.key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const GroupLabel('Storage'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Pill(
                        'Any',
                        selected: storage == null,
                        onTap: () => setModalState(() => storage = null),
                      ),
                      for (final opt in _kStorageOptions)
                        Pill(
                          opt,
                          selected: storage == opt,
                          onTap: () => setModalState(
                            () => storage = storage == opt ? null : opt,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const GroupLabel('Price range'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in _kPricePresets)
                        Pill(
                          p.label,
                          selected: currentMin == p.min && currentMax == p.max,
                          onTap: () => setModalState(() {
                            if (currentMin == p.min && currentMax == p.max) {
                              minPriceController.clear();
                              maxPriceController.clear();
                            } else {
                              minPriceController.text = p.min?.toString() ?? '';
                              maxPriceController.text = p.max?.toString() ?? '';
                            }
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: minPriceController,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setModalState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Min price',
                            prefixText: '₹ ',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: maxPriceController,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setModalState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Max price',
                            prefixText: '₹ ',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const GroupLabel('Trust & extras'),
                  SelectTile(
                    title: 'iCON inspected only',
                    subtitle:
                        'Phones a member of iCON staff has checked in person',
                    icon: Icons.verified_outlined,
                    selected: inspected,
                    trailing: CheckBoxMark(inspected),
                    onTap: () => setModalState(() => inspected = !inspected),
                  ),
                  const SizedBox(height: 8),
                  SelectTile(
                    title: 'Original bill available',
                    subtitle:
                        'Listings where the seller has the purchase invoice',
                    icon: Icons.receipt_long_outlined,
                    selected: hasBill,
                    trailing: CheckBoxMark(hasBill),
                    onTap: () => setModalState(() => hasBill = !hasBill),
                  ),
                  const SizedBox(height: 8),
                  SelectTile(
                    title: 'Box & accessories included',
                    subtitle: 'Includes original box or bundled accessories',
                    icon: Icons.inventory_2_outlined,
                    selected: hasBox,
                    trailing: CheckBoxMark(hasBox),
                    onTap: () => setModalState(() => hasBox = !hasBox),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Showing ${scopeLabel.toLowerCase()}. Change the area from the header.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: LegacyColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setModalState(() {
                            sort = 'newest';
                            brandId = null;
                            condition = null;
                            storage = null;
                            inspected = false;
                            hasBill = false;
                            hasBox = false;
                            minPriceController.clear();
                            maxPriceController.clear();
                          }),
                          child: const Text('Clear'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Show results'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );

  final parsedMin = parseDigits(minPriceController.text);
  final parsedMax = parseDigits(maxPriceController.text);
  minPriceController.dispose();
  maxPriceController.dispose();
  if (apply != true) return null;
  return (
    sort: sort,
    brandId: brandId,
    condition: condition,
    storage: storage,
    inspectedOnly: inspected,
    hasBill: hasBill,
    hasBox: hasBox,
    minPrice: parsedMin,
    maxPrice: parsedMax,
  );
}
