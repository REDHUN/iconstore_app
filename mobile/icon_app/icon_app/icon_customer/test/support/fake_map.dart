// The map package's own interface, which every fake of it has to extend. It comes
// with google_maps_flutter.
// ignore_for_file: depend_on_referenced_packages
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:icon_customer/screens/market/widgets/map_pins.dart';
import 'package:icon_customer/theme/theme.dart';

/// A map without Google: it keeps its camera, moves at once when it is asked to,
/// and draws the pins where they belong on a plain ground.
class FakeMap extends GoogleMapsFlutterPlatform {
  final _events = StreamController<MapEvent<Object?>>.broadcast();
  final camera = ValueNotifier<CameraPosition?>(null);

  Set<Marker> markers = {};
  Set<Circle> circles = {};
  MapConfiguration configuration = const MapConfiguration();

  /// How often the app moved the map, and how often without an animation.
  int moves = 0;
  int jumps = 0;
  int _id = 0;

  static FakeMap install() {
    final fake = FakeMap();
    GoogleMapsFlutterPlatform.instance = fake;
    return fake;
  }

  /// The map moves, and comes to rest.
  void goTo(CameraPosition to, {bool rest = true}) {
    camera.value = to;
    _events.add(CameraMoveEvent(_id, to));
    if (rest) _events.add(CameraIdleEvent(_id));
  }

  void tap(Marker marker) => _events.add(MarkerTapEvent(_id, marker.markerId));

  void _apply(CameraUpdate update) {
    final json = update.toJson() as List;
    final at = camera.value!;
    goTo(switch (json.first) {
      'newCameraPosition' => CameraPosition.fromMap(json[1])!,
      'zoomIn' => CameraPosition(target: at.target, zoom: at.zoom + 1),
      'zoomOut' => CameraPosition(target: at.target, zoom: at.zoom - 1),
      final other => throw UnsupportedError('$other'),
    });
  }

  @override
  Future<void> animateCameraWithConfiguration(
    CameraUpdate cameraUpdate,
    CameraUpdateAnimationConfiguration configuration, {
    required int mapId,
  }) async {
    moves++;
    _apply(cameraUpdate);
  }

  @override
  Future<void> moveCamera(
    CameraUpdate cameraUpdate, {
    required int mapId,
  }) async {
    moves++;
    jumps++;
    _apply(cameraUpdate);
  }

  @override
  Widget buildViewWithConfiguration(
    int creationId,
    PlatformViewCreatedCallback onPlatformViewCreated, {
    required MapWidgetConfiguration widgetConfiguration,
    MapObjects mapObjects = const MapObjects(),
    MapConfiguration mapConfiguration = const MapConfiguration(),
  }) {
    markers = mapObjects.markers;
    circles = mapObjects.circles;
    configuration = mapConfiguration;
    if (creationId != _id || camera.value == null) {
      _id = creationId;
      camera.value = widgetConfiguration.initialCameraPosition;
      scheduleMicrotask(() => onPlatformViewCreated(creationId));
    }
    return _FakeMapView(this);
  }

  @override
  Future<void> init(int mapId) async {}
  @override
  Future<void> updateMapConfiguration(
    MapConfiguration configuration, {
    required int mapId,
  }) async {}
  @override
  Future<void> updateMarkers(
    MarkerUpdates markerUpdates, {
    required int mapId,
  }) async {}
  @override
  Future<void> updateCircles(
    CircleUpdates circleUpdates, {
    required int mapId,
  }) async {}
  @override
  Future<void> updatePolygons(
    PolygonUpdates polygonUpdates, {
    required int mapId,
  }) async {}
  @override
  Future<void> updatePolylines(
    PolylineUpdates polylineUpdates, {
    required int mapId,
  }) async {}
  @override
  Future<void> updateHeatmaps(
    HeatmapUpdates heatmapUpdates, {
    required int mapId,
  }) async {}
  @override
  Future<void> updateTileOverlays({
    required Set<TileOverlay> newTileOverlays,
    required int mapId,
  }) async {}
  @override
  Future<void> updateClusterManagers(
    ClusterManagerUpdates clusterManagerUpdates, {
    required int mapId,
  }) async {}
  @override
  Future<void> updateGroundOverlays(
    GroundOverlayUpdates groundOverlayUpdates, {
    required int mapId,
  }) async {}

  Stream<T> _on<T>() => _events.stream.where((e) => e is T).cast<T>();

  @override
  Stream<CameraMoveStartedEvent> onCameraMoveStarted({required int mapId}) =>
      _on();
  @override
  Stream<CameraMoveEvent> onCameraMove({required int mapId}) => _on();
  @override
  Stream<CameraIdleEvent> onCameraIdle({required int mapId}) => _on();
  @override
  Stream<MarkerTapEvent> onMarkerTap({required int mapId}) => _on();
  @override
  Stream<InfoWindowTapEvent> onInfoWindowTap({required int mapId}) => _on();
  @override
  Stream<MarkerDragStartEvent> onMarkerDragStart({required int mapId}) => _on();
  @override
  Stream<MarkerDragEvent> onMarkerDrag({required int mapId}) => _on();
  @override
  Stream<MarkerDragEndEvent> onMarkerDragEnd({required int mapId}) => _on();
  @override
  Stream<PolylineTapEvent> onPolylineTap({required int mapId}) => _on();
  @override
  Stream<PolygonTapEvent> onPolygonTap({required int mapId}) => _on();
  @override
  Stream<CircleTapEvent> onCircleTap({required int mapId}) => _on();
  @override
  Stream<MapTapEvent> onTap({required int mapId}) => _on();
  @override
  Stream<MapLongPressEvent> onLongPress({required int mapId}) => _on();
  @override
  Stream<ClusterTapEvent> onClusterTap({required int mapId}) => _on();
  @override
  Stream<GroundOverlayTapEvent> onGroundOverlayTap({required int mapId}) =>
      _on();
  @override
  void dispose({required int mapId}) {}
}

class _FakeMapView extends StatelessWidget {
  final FakeMap map;

  const _FakeMapView(this.map);

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppPalette.welcomeFoot,
    child: ValueListenableBuilder(
      valueListenable: map.camera,
      builder: (context, camera, _) => LayoutBuilder(
        builder: (context, box) {
          final padding = map.configuration.padding ?? EdgeInsets.zero;
          final middle = padding.deflateRect(Offset.zero & box.biggest).center;
          final markers = [...map.markers]
            ..sort((a, b) => a.zIndexInt.compareTo(b.zIndexInt));
          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              for (final marker in markers)
                if (marker.icon case final BytesMapBitmap icon)
                  Positioned(
                    left:
                        middle.dx +
                        placeOnMap(
                          marker.position,
                          middle: camera!.target,
                          zoom: camera.zoom,
                        ).dx,
                    top:
                        middle.dy +
                        placeOnMap(
                          marker.position,
                          middle: camera.target,
                          zoom: camera.zoom,
                        ).dy,
                    child: FractionalTranslation(
                      translation: -marker.anchor,
                      child: Image.memory(
                        icon.byteData,
                        scale: icon.imagePixelRatio,
                      ),
                    ),
                  ),
              Positioned(
                left: AppSpacing.s8,
                bottom: padding.bottom,
                child: const Text('Google', key: Key('google name')),
              ),
            ],
          );
        },
      ),
    ),
  );
}
