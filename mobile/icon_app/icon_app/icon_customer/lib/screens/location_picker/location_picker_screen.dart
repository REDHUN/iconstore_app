import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/location_field.dart';
import '../../core/colors/legacy_colors.dart';
import '../../state/market_state.dart';
import 'location_picker_view_model.dart';
import 'widgets/centre_target.dart';
import 'widgets/location_hint.dart';
import '../../theme/app_spacing.dart';

export '../../common/widgets/location_field.dart'
    show LocationChoice, LocationField;
export 'widgets/centre_target.dart'
    show mapFitZoom, mapMetresPerPixel, mapRingFraction;

/// Opens the picker for browsing (a circle, with All India allowed).
Future<LocationChoice?> pickBrowseArea(
  BuildContext context,
  MarketState market,
) => Navigator.push<LocationChoice>(
  context,
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => LocationPickerScreen(
      initial: market.place,
      initialRadiusKm: market.radiusKm,
      title: 'Location',
    ),
  ),
);

/// Opens the picker for an ad (one exact spot, no circle).
Future<MarketPlace?> pickListingLocation(
  BuildContext context, {
  MarketPlace? initial,
}) async {
  final choice = await Navigator.push<LocationChoice>(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => LocationPickerScreen(
        initial: initial,
        withRadius: false,
        title: 'Where is the phone?',
      ),
    ),
  );
  return choice?.place;
}

class LocationPickerScreen extends StatelessWidget {
  final MarketPlace? initial;
  final double initialRadiusKm;
  final bool withRadius;
  final String title;

  const LocationPickerScreen({
    super.key,
    this.initial,
    this.initialRadiusKm = MarketState.defaultRadiusKm,
    this.withRadius = true,
    this.title = 'Location',
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LocationPickerViewModel(
        initial: initial,
        initialRadiusKm: initialRadiusKm,
        withRadius: withRadius,
      ),
      child: _LocationPickerView(title: title, withRadius: withRadius),
    );
  }
}

class _LocationPickerView extends StatefulWidget {
  final String title;
  final bool withRadius;

  const _LocationPickerView({required this.title, required this.withRadius});

  @override
  State<_LocationPickerView> createState() => _LocationPickerViewState();
}

class _LocationPickerViewState extends State<_LocationPickerView> {
  // Map controller and viewport measurement stay local as purely visual map state.
  GoogleMapController? _map;
  bool _selfMove = false;
  Size? _mapBox;

  @override
  void initState() {
    super.initState();
    context.read<LocationPickerViewModel>().onRequestCameraMove = _moveCamera;
  }

  @override
  void dispose() {
    _map?.dispose();
    super.dispose();
  }

  /// Fit the camera so the radius ring fills its share of the viewport.
  ///
  /// The ring is drawn in pixels from the camera's zoom, so a camera that has
  /// not been fitted makes it the wrong size rather than absent. Opening on the
  /// whole-country fallback at zoom 4.2 put a 25 km ring at about six pixels
  /// across, hidden behind the pin — which read as the radius not showing at
  /// all. Fitting on open is what keeps the ring and the map agreeing.
  ///
  /// [animate] is false for the first fit: there is nothing on screen yet worth
  /// flying away from, and animating across the country on open is just a wait.
  void _moveCamera({bool animate = true}) {
    if (!mounted) return;
    final vm = context.read<LocationPickerViewModel>();
    final zoom = mapFitZoom(
      radiusKm: widget.withRadius ? vm.radiusKm : 2.0,
      lat: vm.centre.latitude,
      viewportShortSide:
          _mapBox?.shortestSide ?? MediaQuery.sizeOf(context).shortestSide,
    );
    final update = CameraUpdate.newLatLngZoom(vm.centre, zoom);
    _selfMove = true;
    if (animate) {
      _map?.animateCamera(update);
    } else {
      _map?.moveCamera(update);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LegacyColors.white,
      body: SafeArea(
        child: Consumer<LocationPickerViewModel>(
          builder: (context, vm, _) => Column(
            children: [
              _bar(context),
              _searchBox(vm),
              if (vm.error != null) _errorNote(vm),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(child: _mapView(context, vm)),
                    if (vm.showingSuggestions)
                      Positioned.fill(child: _suggestionList(vm)),
                  ],
                ),
              ),
              _footer(context, vm),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 6, 8, 2),
    child: Row(
      children: [
        IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Close',
          onPressed: () => Navigator.pop(context),
        ),
        Expanded(
          child: Text(
            widget.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
        ),
        const SizedBox(width: 48),
      ],
    ),
  );

  Widget _searchBox(LocationPickerViewModel vm) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.page, 4, AppSpacing.page, 10),
    child: TextField(
      controller: vm.searchController,
      focusNode: vm.searchFocus,
      onChanged: vm.onQueryChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search for a city or area',
        prefixIcon: const Icon(Icons.search, size: 20),
        filled: true,
        fillColor: LegacyColors.imageBackground,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(99),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(99),
          borderSide: const BorderSide(color: LegacyColors.primary),
        ),
        suffixIcon: vm.searchController.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(
                  Icons.cancel,
                  size: 18,
                  color: LegacyColors.textSecondary,
                ),
                tooltip: 'Clear search',
                onPressed: vm.clearSearch,
              ),
      ),
    ),
  );

  Widget _errorNote(LocationPickerViewModel vm) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, 10),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: LegacyColors.warningSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: LegacyColors.warning.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 17,
            color: LegacyColors.warning,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              vm.error!,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: LegacyColors.warning,
              ),
            ),
          ),
          TextButton(
            onPressed: vm.openSettings,
            style: TextButton.styleFrom(
              foregroundColor: LegacyColors.warning,
              visualDensity: VisualDensity.compact,
            ),
            child: const Text('Settings', style: TextStyle(fontSize: 12.5)),
          ),
        ],
      ),
    ),
  );

  Widget _suggestionList(LocationPickerViewModel vm) {
    return Material(
      color: LegacyColors.white,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          if (vm.searching)
            const LinearProgressIndicator(
              minHeight: 2,
              color: LegacyColors.primary,
            ),
          _currentLocationTile(vm),
          for (final s in vm.suggestions)
            ListTile(
              leading: const Icon(
                Icons.place_outlined,
                color: LegacyColors.textPrimary,
              ),
              title: Text(
                '${s['name']}',
                style: const TextStyle(fontSize: 15.5),
              ),
              subtitle: '${s['detail']}'.isEmpty
                  ? null
                  : Text(
                      '${s['detail']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: LegacyColors.textSecondary,
                      ),
                    ),
              shape: const Border(
                bottom: BorderSide(color: LegacyColors.divider),
              ),
              onTap: () => vm.choosePlace('${s['place_id']}'),
            ),
          if (!vm.searching &&
              vm.suggestions.isEmpty &&
              vm.searchController.text.trim().length >= 2)
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 28, 20, 20),
              child: Text(
                'No places match that. Try a nearby town or district.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: LegacyColors.textSecondary,
                  fontSize: 13.5,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _currentLocationTile(LocationPickerViewModel vm) => ListTile(
    leading: vm.resolving
        ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: LegacyColors.primary,
            ),
          )
        : const Icon(Icons.my_location_rounded, color: LegacyColors.primary),
    title: const Text(
      'Use my current location',
      style: TextStyle(
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        color: LegacyColors.primary,
      ),
    ),
    shape: const Border(bottom: BorderSide(color: LegacyColors.divider)),
    onTap: vm.resolving ? null : () => vm.useCurrentLocation(),
  );

  Widget _mapView(BuildContext context, LocationPickerViewModel vm) {
    return Stack(
      children: [
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, box) {
              _mapBox = box.biggest;
              return GoogleMap(
                initialCameraPosition: vm.startPosition,
                onMapCreated: (c) {
                  _map = c;
                  // Always, not just when a place is already picked: with
                  // nothing picked the camera sits on the country-wide
                  // fallback, which is exactly the case where the ring came
                  // out too small to see.
                  _moveCamera(animate: false);
                },
                onTap: (t) => _map?.animateCamera(CameraUpdate.newLatLng(t)),
                onCameraMoveStarted: () => vm.moving.value = true,
                onCameraMove: (pos) => vm.camera.value = pos,
                onCameraIdle: () {
                  vm.moving.value = false;
                  if (_selfMove) {
                    _selfMove = false;
                  } else {
                    vm.nameSpot(vm.camera.value.target);
                  }
                },
                myLocationEnabled: false,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
              );
            },
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CentreTarget(
              camera: vm.camera,
              moving: vm.moving,
              radiusKm: widget.withRadius ? vm.radiusKm : null,
            ),
          ),
        ),
        Positioned(
          right: 14,
          top: 14,
          child: FloatingActionButton.small(
            heroTag: 'picker-locate',
            backgroundColor: LegacyColors.white,
            foregroundColor: LegacyColors.primary,
            onPressed: vm.resolving ? null : () => vm.useCurrentLocation(),
            tooltip: 'Use my current location',
            child: const Icon(Icons.my_location_rounded, size: 18),
          ),
        ),
        if (vm.picked == null)
          Positioned(
            left: 20,
            right: 20,
            bottom: 16,
            child: LocationHint(
              widget.withRadius
                  ? 'Move the map to put your area inside the circle, search for it '
                        'above, or use your current location.'
                  : 'Move the map to put the pin where the phone is, search for the '
                        'area above, or use your current location.',
            ),
          ),
      ],
    );
  }

  Widget _footer(BuildContext context, LocationPickerViewModel vm) {
    final picked = vm.picked;
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: LegacyColors.white,
        border: Border(top: BorderSide(color: LegacyColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (picked != null) ...[
            Row(
              children: [
                const Icon(Icons.place, size: 17, color: LegacyColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        picked.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (picked.label.isNotEmpty)
                        Text(
                          picked.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: LegacyColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          if (widget.withRadius) ...[
            Row(
              children: [
                const Text(
                  'Search within',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: LegacyColors.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  MarketState.radiusText(vm.radiusKm),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: LegacyColors.primary,
                  ),
                ),
              ],
            ),
            Slider(
              value: MarketState.radiusChoices
                  .indexOf(vm.radiusKm)
                  .toDouble()
                  .clamp(0, 5),
              min: 0,
              max: (MarketState.radiusChoices.length - 1).toDouble(),
              divisions: MarketState.radiusChoices.length - 1,
              activeColor: LegacyColors.primary,
              onChanged: (v) =>
                  vm.setRadius(MarketState.radiusChoices[v.round()]),
            ),
          ],
          Row(
            children: [
              if (widget.withRadius) ...[
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: () =>
                        Navigator.pop(context, LocationChoice.anywhere),
                    child: const Text('All India'),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                flex: 2,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    backgroundColor: LegacyColors.primary,
                    foregroundColor: LegacyColors.white,
                  ),
                  onPressed: picked == null
                      ? null
                      : () => Navigator.pop(
                          context,
                          LocationChoice(picked, vm.radiusKm),
                        ),
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
