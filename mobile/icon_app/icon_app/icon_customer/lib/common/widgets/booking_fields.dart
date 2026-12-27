import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/booking_slots.dart';
import '../../core/di/service_locator.dart';
import '../../core/format.dart';
import '../../repositories/catalog_repository.dart';
import '../../theme/theme.dart';
import 'common.dart';
import 'shimmer.dart';

/// Horizontal date chips (next 7 days) + time slot chips. A slot that has begun,
/// and a day on which none is left, are pale and cannot be chosen.
class DateSlotPicker extends StatelessWidget {
  final String? date;
  final String? slot;
  final ValueChanged<String> onDate;
  final ValueChanged<String> onSlot;

  /// The time it is.
  final DateTime now;

  const DateSlotPicker({
    super.key,
    this.date,
    this.slot,
    required this.onDate,
    required this.onSlot,
    required this.now,
  });

  @override
  Widget build(BuildContext context) {
    final days = bookingDays(now);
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
              return _Closed(
                closed: !dayIsOpen(value, now),
                child: InkWell(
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
              _Closed(
                closed: date != null && !slotIsOpen(date!, s.$1, now),
                child: Pill(
                  s.$2,
                  selected: slot == s.$1,
                  onTap: () => onSlot(s.$1),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Something to choose that is over, when [closed]: pale, and a screen reader says
/// that it cannot be chosen.
class _Closed extends StatelessWidget {
  final bool closed;
  final Widget child;

  const _Closed({required this.closed, required this.child});

  @override
  Widget build(BuildContext context) => !closed
      ? child
      : Semantics(
          container: true,
          enabled: false,
          child: IgnorePointer(
            child: Opacity(opacity: AppSell.closed, child: child),
          ),
        );
}

/// One of the fields of an address: what it is called, how it is typed and
/// filled in by the phone, and what must be in it.
typedef AddressField = ({
  TextEditingController controller,
  String label,
  String autofill,
  TextCapitalization capitals,
  TextInputType? keyboard,
  TextInputAction action,
  FormFieldValidator<String>? check,
});

/// The four fields of an address. [field] draws them another way than the ones
/// of the app, and [stacked] puts the town and the PIN code under each other.
class AddressFields extends StatelessWidget {
  final TextEditingController street;
  final TextEditingController street2;
  final TextEditingController city;
  final TextEditingController zip;
  final Widget Function(AddressField field)? field;
  final double gap;
  final bool stacked;

  const AddressFields({
    super.key,
    required this.street,
    required this.street2,
    required this.city,
    required this.zip,
    this.field,
    this.gap = 10,
    this.stacked = false,
  });

  static String? _required(String? typed) =>
      (typed ?? '').trim().isEmpty ? 'Required' : null;

  static String? _pin(String? typed) =>
      (typed ?? '').trim().length < 5 ? 'Valid PIN' : null;

  static Widget _own(AddressField f) => TextFormField(
    controller: f.controller,
    keyboardType: f.keyboard,
    autofillHints: [f.autofill],
    textCapitalization: f.capitals,
    textInputAction: f.action,
    decoration: InputDecoration(labelText: f.label),
    validator: f.check,
  );

  @override
  Widget build(BuildContext context) {
    final draw = field ?? _own;
    final town = draw((
      controller: city,
      label: 'City *',
      autofill: AutofillHints.addressCity,
      capitals: TextCapitalization.words,
      keyboard: null,
      action: TextInputAction.next,
      check: _required,
    ));
    final pin = draw((
      controller: zip,
      label: 'PIN code *',
      autofill: AutofillHints.postalCode,
      capitals: TextCapitalization.none,
      keyboard: TextInputType.number,
      action: TextInputAction.done,
      check: _pin,
    ));
    // Wrapped in an AutofillGroup so Android treats the four inputs as one
    // address and can fill them together; the hints below are what it
    // matches on. Without this a customer booking a doorstep repair types
    // their whole address by hand every time.
    return AutofillGroup(
      child: Column(
        children: [
          draw((
            controller: street,
            label: 'House no., street, area *',
            autofill: AutofillHints.streetAddressLine1,
            capitals: TextCapitalization.words,
            keyboard: null,
            action: TextInputAction.next,
            check: _required,
          )),
          SizedBox(height: gap),
          draw((
            controller: street2,
            label: 'Landmark (optional)',
            autofill: AutofillHints.streetAddressLine2,
            capitals: TextCapitalization.words,
            keyboard: null,
            action: TextInputAction.next,
            check: null,
          )),
          SizedBox(height: gap),
          if (stacked) ...[
            town,
            SizedBox(height: gap),
            pin,
          ] else
            Row(
              crossAxisAlignment: field == null
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Expanded(child: town),
                SizedBox(width: gap),
                Expanded(child: pin),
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
