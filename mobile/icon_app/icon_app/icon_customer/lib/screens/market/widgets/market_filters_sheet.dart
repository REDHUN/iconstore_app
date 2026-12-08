import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../core/colors/app_colors.dart';
import '../market_view_model.dart';

/// Result returned when applying the Marketplace filters bottom sheet.
typedef MarketFilterSelection = ({
  String sort,
  String? condition,
  bool inspectedOnly,
  int? maxPrice,
});

/// Opens the Marketplace filters modal sheet and returns chosen values on Apply.
Future<MarketFilterSelection?> showMarketFiltersSheet(
  BuildContext context, {
  required String initialSort,
  required String? initialCondition,
  required bool initialInspectedOnly,
  required int? initialMaxPrice,
  required String scopeLabel,
}) async {
  final priceController = TextEditingController(
    text: initialMaxPrice?.toString() ?? '',
  );
  var sort = initialSort;
  var inspected = initialInspectedOnly;
  String? condition = initialCondition;

  final apply = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (c) => StatefulBuilder(
      builder: (c, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.of(c).viewInsets.bottom,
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
                  for (final e in BrowseListingsViewModel.baseSorts.entries)
                    Pill(
                      e.value,
                      selected: sort == e.key,
                      onTap: () => setModalState(() => sort = e.key),
                    ),
                ],
              ),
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
              const GroupLabel('Trust'),
              SelectTile(
                title: 'iCON inspected only',
                subtitle: 'Phones a member of iCON staff has checked in person',
                icon: Icons.verified_outlined,
                selected: inspected,
                trailing: CheckBoxMark(inspected),
                onTap: () => setModalState(() => inspected = !inspected),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Max price',
                  prefixText: '₹ ',
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Showing ${scopeLabel.toLowerCase()}. Change the area from the header.',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setModalState(() {
                        sort = 'newest';
                        condition = null;
                        inspected = false;
                        priceController.clear();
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
    ),
  );

  final parsedPrice = int.tryParse(
    priceController.text.replaceAll(RegExp(r'\D'), ''),
  );
  priceController.dispose();
  if (apply != true) return null;
  return (
    sort: sort,
    condition: condition,
    inspectedOnly: inspected,
    maxPrice: parsedPrice,
  );
}
