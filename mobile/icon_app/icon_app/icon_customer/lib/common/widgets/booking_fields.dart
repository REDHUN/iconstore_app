import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/format.dart';
import '../../repositories/catalog_repository.dart';
import '../../theme/theme.dart';
import 'common.dart';
import 'shimmer.dart';

const kSlots = [
  ('09_12', '9 AM - 12 PM'),
  ('12_15', '12 PM - 3 PM'),
  ('15_18', '3 PM - 6 PM'),
  ('18_21', '6 PM - 9 PM'),
];

/// Horizontal date chips (next 7 days) + time slot chips.
class DateSlotPicker extends StatelessWidget {
  final String? date;
  final String? slot;
  final ValueChanged<String> onDate;
  final ValueChanged<String> onSlot;
  const DateSlotPicker({
    super.key,
    this.date,
    this.slot,
    required this.onDate,
    required this.onSlot,
  });

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = List.generate(7, (i) => today.add(Duration(days: i)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Date',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 70,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final d = days[i];
              final value = isoDate(d);
              final selected = value == date;
              return InkWell(
                onTap: () {
                  AppHaptics.tap();
                  onDate(value);
                },
                borderRadius: BorderRadius.circular(16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutCubic,
                  width: 66,
                  decoration: BoxDecoration(
                    color: selected
                        ? context.colors.textPrimary
                        : context.colors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? context.colors.textPrimary
                          : context.colors.borderHairline,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        i == 0 ? 'Today' : DateFormat('EEE').format(d),
                        style: TextStyle(
                          fontSize: 12,
                          color: selected
                              ? context.colors.markOn(
                                  context.colors.textPrimary,
                                )
                              : context.colors.textSecondary,
                        ),
                      ),
                      Text(
                        DateFormat('d MMM').format(d),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? context.colors.textOnInverse
                              : context.colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Time slot',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in kSlots)
              Pill(s.$2, selected: slot == s.$1, onTap: () => onSlot(s.$1)),
          ],
        ),
      ],
    );
  }
}

class AddressFields extends StatelessWidget {
  final TextEditingController street;
  final TextEditingController street2;
  final TextEditingController city;
  final TextEditingController zip;
  const AddressFields({
    super.key,
    required this.street,
    required this.street2,
    required this.city,
    required this.zip,
  });

  @override
  Widget build(BuildContext context) {
    // Wrapped in an AutofillGroup so Android treats the four inputs as one
    // address and can fill them together; the hints below are what it
    // matches on. Without this a customer booking a doorstep repair types
    // their whole address by hand every time.
    return AutofillGroup(
      child: Column(
        children: [
          TextFormField(
            controller: street,
            autofillHints: const [AutofillHints.streetAddressLine1],
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'House no., street, area *',
            ),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: street2,
            autofillHints: const [AutofillHints.streetAddressLine2],
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Landmark (optional)'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: city,
                  autofillHints: const [AutofillHints.addressCity],
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'City *'),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Required' : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: zip,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.postalCode],
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(labelText: 'PIN code *'),
                  validator: (v) =>
                      (v ?? '').trim().length < 5 ? 'Valid PIN' : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// ViewModel loading available service centres for [StorePicker].
class StorePickerViewModel extends ChangeNotifier {
  final CatalogRepository _catalog;
  final String service;

  StorePickerViewModel({required this.service, CatalogRepository? catalog})
    : _catalog = catalog ?? resolve<CatalogRepository>();

  bool _loading = true;
  Object? _error;
  List<dynamic> _stores = const [];

  bool get loading => _loading;
  Object? get error => _error;
  List<dynamic> get stores => _stores;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _stores = await _catalog.fetchStores(service);
    } catch (e) {
      _error = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}

class StorePicker extends StatelessWidget {
  final String service;
  final int? selected;
  final ValueChanged<int> onChanged;
  const StorePicker({
    super.key,
    required this.service,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => StorePickerViewModel(service: service)..load(),
      child: Consumer<StorePickerViewModel>(
        builder: (context, vm, _) {
          if (vm.loading) return const ShimmerStoreOptions();
          if (vm.error != null) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  Text('${vm.error}', textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: vm.load,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }
          final stores = vm.stores;
          return Column(
            children: [
              if (stores.isEmpty) const Text('No stores available'),
              for (final s in stores)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SelectTile(
                    icon: Icons.location_on_outlined,
                    title: '${s['name']}',
                    subtitle: '${s['address']}\n${s['opening_hours'] ?? ''}',
                    selected: selected == s['id'],
                    onTap: () => onChanged(s['id'] as int),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
