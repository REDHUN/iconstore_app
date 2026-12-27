import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../common/widgets/common.dart';
import '../../../state/market_state.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import 'map_cards.dart';
import 'map_pin_icons.dart';
import 'map_pins.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The Marketplace's phones on Google's map, and in a row of cards at its foot.
///
/// One phone is always the chosen one: its pin is dark and its card is the first
/// in sight. A swipe over the cards chooses another and takes the map there; a
/// tap on a pin chooses another and brings its card.
/// ─────────────────────────────────────────────────────────────────────────────
class BrowseMapView extends StatefulWidget {
  final List<dynamic> items;
  final MarketState market;
  final bool loading;

  /// The server has more phones than are in [items].
  final bool hasMore;

  /// The phones could not be read; [onRetry] asks again.
  final bool failed;
  final VoidCallback? onRetry;

  final ValueChanged<Map<String, dynamic>> onOpenListing;
  final Future<void> Function(LatLng center) onSearchArea;

  /// How much of the map's top is under something else.
  final double topOverlayPadding;

  const BrowseMapView({
    super.key,
    required this.items,
    required this.market,
    required this.loading,
    required this.onOpenListing,
    required this.onSearchArea,
    this.hasMore = false,
    this.failed = false,
    this.onRetry,
    this.topOverlayPadding = 0,
  });

  @override
  State<BrowseMapView> createState() => _BrowseMapViewState();
}

class _BrowseMapViewState extends State<BrowseMapView> {
  GoogleMapController? _map;
  final _cards = ScrollController(keepScrollOffset: false);

  late MapPinIcons _icons;
  bool _begun = false;
  (double, TextStyle, double, Color)? _drawnFor;

  List<MapPhone> _phones = const [];
  List<MapPin> _pins = const [];
  int? _chosen;

  /// Where the map stands, and where it stood when the pins were last grouped.
  late CameraPosition _camera;
  late CameraPosition _groupedAt;

  /// The app is moving the map itself, and the buyer is not. The map does not
  /// say which of the two it is; a finger that slides over it does.
  bool _ours = true;
  Offset? _finger;

  bool _moved = false;
  bool _searching = false;

  MarketPlace? _place;
  double _radius = 0;

  String? _style;
  Size _box = Size.zero;
  EdgeInsets _padding = EdgeInsets.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pixels = MediaQuery.devicePixelRatioOf(context);
    final words = AppMarket.pinWords(context.text);
    final size = words.fontSize!;
    final scale = (MediaQuery.textScalerOf(context).scale(size) / size).clamp(
      1.0,
      AppMarket.pinMostScale,
    );
    final market = context.market;
    final drawnFor = (pixels, words, scale, market.fill);
    if (_drawnFor != drawnFor) {
      if (_drawnFor != null) _icons.dispose();
      _drawnFor = drawnFor;
      _icons = MapPinIcons(
        words: words,
        colors: market,
        pixels: pixels,
        scale: scale,
        onReady: () {
          if (mounted) setState(() {});
        },
      );
      if (_begun) _group();
    }
    if (!_begun) _begin();
  }

  void _begin() {
    _begun = true;
    _place = widget.market.place;
    _radius = widget.market.radiusKm;
    _phones = mapPhones(widget.items, nearestFirst: _place != null);
    _chosen = _phones.firstOrNull?.id;
    _camera = _place != null
        ? _over(_place!)
        : _phones.isNotEmpty
        ? CameraPosition(target: _phones.first.at, zoom: AppMarket.mapPhoneZoom)
        : const CameraPosition(
            target: LatLng(20.5937, 78.9629),
            zoom: AppMarket.mapIndiaZoom,
          );
    _group();
    unawaited(_readStyle());
  }

  /// Without its colours it is Google's ordinary map, and works the same.
  Future<void> _readStyle() async {
    try {
      final style = await DefaultAssetBundle.of(
        context,
      ).loadString(AppMarket.mapStyle);
      if (mounted) setState(() => _style = style);
    } catch (_) {}
  }

  CameraPosition _over(MarketPlace place) {
    final at = LatLng(place.lat, place.lng);
    return CameraPosition(
      target: at,
      zoom: zoomFor(
        at,
        radiusKm: widget.market.radiusKm,
        room: MediaQuery.sizeOf(context).width * AppMarket.mapScope,
      ),
    );
  }

  @override
  void didUpdateWidget(BrowseMapView old) {
    super.didUpdateWidget(old);
    final market = widget.market;
    if (market.place != _place || market.radiusKm != _radius) {
      _place = market.place;
      _radius = market.radiusKm;
      // Searching here leaves the map where it is; another place is gone to.
      if (!_searching) {
        _moved = false;
        if (_place != null) _go(_over(_place!));
      }
    }
    if (old.loading && !widget.loading) _searching = false;
    // Emptied to be filled again: the phones stay until the answer is here.
    if (widget.loading && widget.items.isEmpty) return;
    _take(mapPhones(widget.items, nearestFirst: _place != null));
  }

  void _take(List<MapPhone> phones) {
    final before = _phones.indexWhere((p) => p.id == _chosen);
    _phones = phones;
    _group();
    var at = phones.indexWhere((p) => p.id == _chosen);
    if (at < 0) {
      _chosen = phones.firstOrNull?.id;
      at = 0;
      if (phones.isNotEmpty && !_inSight(phones.first.at)) {
        _go(
          CameraPosition(
            target: phones.first.at,
            zoom: _camera.zoom < AppMarket.mapTownZoom
                ? AppMarket.mapPhoneZoom
                : _camera.zoom,
          ),
        );
      }
    }
    if (at != before) _bringCard(at, jump: true);
  }

  @override
  void dispose() {
    _icons.dispose();
    _cards.dispose();
    _map?.dispose();
    super.dispose();
  }

  // ── The pins ───────────────────────────────────────────────────────────────

  void _group() {
    _groupedAt = _camera;
    _pins = groupPins(
      _phones,
      zoom: _camera.zoom,
      bearing: _camera.bearing,
      sizeOf: _icons.sizeOf,
    );
    unawaited(_icons.prepare(_pins));
  }

  bool get _groupsAreOld =>
      (_camera.zoom - _groupedAt.zoom).abs() > 0.01 ||
      (_camera.bearing - _groupedAt.bearing).abs() > 0.5;

  void _tapPin(MapPin pin) {
    if (pin.phones.length > AppMarket.pinMany &&
        !pin.oneSpot &&
        _camera.zoom < AppMarket.pinZoomMost) {
      _go(
        CameraPosition(
          target: pin.at,
          bearing: _camera.bearing,
          zoom: math.min(
            _camera.zoom + AppMarket.pinZoomIn,
            AppMarket.pinZoomMost,
          ),
        ),
      );
      return;
    }
    AppHaptics.tap();
    final next = pin.next(_chosen);
    _choose(next.id);
    _bringCard(_phones.indexWhere((p) => p.id == next.id));
  }

  void _choose(int id) {
    setState(() => _chosen = id);
    final pin = _pins.where((p) => p.holds(id)).firstOrNull;
    if (pin != null) {
      _go(
        CameraPosition(
          target: pin.at,
          zoom: _camera.zoom,
          bearing: _camera.bearing,
        ),
      );
    }
  }

  // ── The cards ──────────────────────────────────────────────────────────────

  void _bringCard(int index, {bool jump = false}) {
    // After a change of the phones the row has to be laid out again first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_cards.hasClients) return;
      final to = index * MapCards.stepOf(_box.width);
      if (jump || context.reducedMotion) {
        _cards.jumpTo(to);
      } else {
        unawaited(
          _cards.animateTo(
            to,
            duration: AppMarket.mapMove,
            curve: AppMarket.mapMoveCurve,
          ),
        );
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _stopAt(int index) {
    final id = _phones[index].id;
    if (id != _chosen) _choose(id);
  }

  // ── The camera ─────────────────────────────────────────────────────────────

  Size get _room =>
      Size(_box.width, math.max(0, _box.height - _padding.vertical));

  bool _inSight(LatLng at) {
    final place = placeOnMap(
      at,
      middle: _camera.target,
      zoom: _camera.zoom,
      bearing: _camera.bearing,
    );
    return place.dx.abs() < _room.width / 2 &&
        place.dy.abs() < _room.height / 2;
  }

  void _go(CameraPosition to, {bool jump = false}) =>
      _move(CameraUpdate.newCameraPosition(to), jump: jump);

  void _move(CameraUpdate update, {bool jump = false}) {
    final map = _map;
    if (map == null) return;
    _ours = true;
    final moving = jump || context.reducedMotion
        ? map.moveCamera(update)
        : map.animateCamera(update, duration: AppMarket.mapMove);
    // The map may be gone by the time it is asked.
    unawaited(moving.catchError((_) {}));
  }

  void _showAll() => _go(
    fitPhones(_phones, room: _room, pin: _icons.sizeOf(_pins.first).height),
  );

  void _onFinger(PointerMoveEvent event) {
    final from = _finger;
    if (from != null && (event.position - from).distance > kTouchSlop) {
      _ours = false;
      _finger = null;
    }
  }

  void _onCameraMove(CameraPosition to) {
    _camera = to;
    if (!_ours && !_moved) setState(() => _moved = true);
  }

  void _onCameraIdle() {
    _ours = false;
    if (_groupsAreOld) setState(_group);
  }

  Future<void> _searchHere() async {
    setState(() {
      _moved = false;
      _searching = true;
    });
    await widget.onSearchArea(_camera.target);
    // The same place as before is not asked for again.
    if (mounted && !widget.loading) setState(() => _searching = false);
  }

  // ── Building ───────────────────────────────────────────────────────────────

  Set<Marker> get _markers => {
    for (final pin in _pins)
      if (_icons.of(pin, chosen: pin.holds(_chosen)) case final icon?)
        Marker(
          markerId: MarkerId(pin.key),
          position: pin.at,
          anchor: MapPinIcons.anchor,
          zIndexInt: pin.holds(_chosen)
              ? 2
              : pin.inspected
              ? 1
              : 0,
          icon: icon,
          // Never seen, because the tap does something else: it is the only
          // name for a screen reader that the map has for a pin.
          infoWindow: InfoWindow(title: pin.name),
          consumeTapEvents: true,
          onTap: () => _tapPin(pin),
        ),
  };

  Set<Circle> get _circles => {
    if (_place case final place?)
      Circle(
        circleId: const CircleId('browse_scope'),
        center: LatLng(place.lat, place.lng),
        radius: _radius * 1000,
        fillColor: context.market.scopeFill,
        strokeColor: context.market.scopeLine,
        strokeWidth: AppMarket.scopeWidth,
      ),
  };

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wider = _box.width != 0 && _box.width != box.maxWidth;
      _box = box.biggest;
      if (wider && _phones.isNotEmpty) {
        _bringCard(_phones.indexWhere((p) => p.id == _chosen), jump: true);
      }
      return MediaQuery.withClampedTextScaling(
        maxScaleFactor: _box.height < AppMarket.mapShort
            ? AppMarket.mapMostTextShort
            : AppMarket.mapMostText,
        child: Builder(builder: _layers),
      );
    },
  );

  Widget _layers(BuildContext context) {
    final cards = _phones.isEmpty ? 0.0 : MapCards.heightOf(context);
    final foot = _phones.isEmpty
        ? AppMarket.mapCardFoot
        : cards + AppMarket.mapCardFoot + AppMarket.mapButtonsFoot;
    final pillTop = widget.topOverlayPadding + AppMarket.mapPillTop;

    // Nothing of ours is ever on Google's name: it stands over the cards, and at
    // the very foot when there are none.
    final padding = EdgeInsets.only(
      top: pillTop + AppMarket.mapPill,
      bottom: _phones.isEmpty
          ? 0
          : cards + AppMarket.mapCardFoot + AppMarket.googleRoom,
    );
    if (padding != _padding) {
      _padding = padding;
      // The map answers this with a small move of its own.
      _ours = true;
    }

    const column = AppMarket.mapButton * 3 + AppMarket.mapButtonGap;
    final beside = _box.height - foot - pillTop - AppMarket.mapSearch < column;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Listener(
            onPointerDown: (event) => _finger = event.position,
            onPointerMove: _onFinger,
            child: GoogleMap(
              initialCameraPosition: _camera,
              style: _style,
              padding: padding,
              markers: _markers,
              circles: _circles,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
              // Seen at a slant, pins that stand apart would run together.
              tiltGesturesEnabled: false,
              onMapCreated: (map) {
                _map = map;
                // It starts in the middle of the whole map, and from here on
                // in the middle of what is free of the cards.
                _go(_camera, jump: true);
              },
              onCameraMove: _onCameraMove,
              onCameraIdle: _onCameraIdle,
            ),
          ),
        ),
        Positioned(
          top: pillTop,
          left: AppSpacing.page,
          right: AppSpacing.page,
          child: Center(child: _pill(context)),
        ),
        Positioned(
          right: AppMarket.mapButtonsSide,
          bottom: foot,
          child: _MapButtons(
            beside: beside,
            onNearer: () => _move(CameraUpdate.zoomIn()),
            onFurther: () => _move(CameraUpdate.zoomOut()),
            onAll: _phones.isEmpty ? null : _showAll,
          ),
        ),
        if (_phones.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: AppMarket.mapCardFoot,
            height: cards,
            child: MapCards(
              phones: _phones,
              controller: _cards,
              onOpen: widget.onOpenListing,
              onStop: _stopAt,
            ),
          ),
      ],
    );
  }

  Widget _pill(BuildContext context) {
    if (_moved || _searching) {
      return _MapPill(
        words: 'Search this area',
        waiting: widget.loading,
        onTap: widget.loading ? null : _searchHere,
        dark: true,
      );
    }
    if (widget.loading) {
      return const _MapPill(words: 'Finding phones', waiting: true);
    }
    if (widget.failed) {
      return _MapPill(
        words: 'Could not load phones. Try again',
        glyph: null,
        onTap: widget.onRetry,
        dark: true,
      );
    }
    final count = _phones.length;
    if (count == 0) return const _MapPill(words: 'No phones in this area');
    final more = widget.hasMore ? '+' : '';
    return _MapPill(
      number: '$count$more ${count == 1 && more.isEmpty ? 'phone' : 'phones'}',
      words: ' in this area',
    );
  }
}

/// The words under the top of the map: how many phones there are, or in dark
/// blue something to tap.
class _MapPill extends StatelessWidget {
  final String number;
  final String words;
  final AppGlyph? glyph;
  final bool waiting;
  final bool dark;
  final VoidCallback? onTap;

  const _MapPill({
    required this.words,
    this.number = '',
    this.glyph = AppGlyph.search,
    this.waiting = false,
    this.dark = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final market = context.market;
    final ink = dark ? market.onFill : market.mark;
    final body = Container(
      constraints: BoxConstraints(
        minHeight: dark ? AppMarket.mapSearch : AppMarket.mapPill,
      ),
      padding: AppMarket.mapPillPad,
      decoration: BoxDecoration(
        color: dark ? market.fill : context.colors.surface,
        borderRadius: AppRadius.chipR,
        boxShadow: context.market.cardShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (waiting)
            SizedBox.square(
              dimension: AppMarket.mapWait,
              child: CircularProgressIndicator(
                strokeWidth: AppMarket.mapWaitLine,
                color: ink,
              ),
            )
          else if (dark && glyph != null)
            AppIcon(glyph!, size: AppMarket.mapPillIcon, color: ink),
          if (waiting || (dark && glyph != null))
            const SizedBox(width: AppSpacing.s8),
          Flexible(
            child: Text.rich(
              TextSpan(
                children: [
                  if (number.isNotEmpty)
                    TextSpan(
                      text: number,
                      style: AppMarket.mapCountNumber(text),
                    ),
                  TextSpan(text: words),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: dark
                  ? AppMarket.button(text, market.onFill)
                  : AppMarket.mapCount(text),
            ),
          ),
        ],
      ),
    );
    if (!dark) {
      return Semantics(
        liveRegion: true,
        label: '$number$words',
        excludeSemantics: true,
        child: body,
      );
    }
    return AppPressable(
      onTap: onTap,
      semanticLabel: words,
      enforceMinTap: false,
      child: body,
    );
  }
}

/// Nearer, further, and all the phones at once.
class _MapButtons extends StatelessWidget {
  /// Side by side, on a screen too short for one over the other.
  final bool beside;
  final VoidCallback onNearer;
  final VoidCallback onFurther;
  final VoidCallback? onAll;

  const _MapButtons({
    required this.beside,
    required this.onNearer,
    required this.onFurther,
    required this.onAll,
  });

  @override
  Widget build(BuildContext context) {
    final ground = BoxDecoration(
      color: context.colors.surface,
      borderRadius: AppRadius.chipR,
      boxShadow: context.market.cardShadow,
    );
    final way = beside ? Axis.horizontal : Axis.vertical;
    return Flex(
      direction: way,
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: ground,
          child: Flex(
            direction: way,
            mainAxisSize: MainAxisSize.min,
            children: [
              _button(context, AppGlyph.plus, 'Zoom in', onNearer),
              SizedBox(
                width: beside ? AppSize.hairline : AppMarket.mapButtonRule,
                height: beside ? AppMarket.mapButtonRule : AppSize.hairline,
                child: ColoredBox(color: context.market.fieldRule),
              ),
              _button(context, AppGlyph.minus, 'Zoom out', onFurther),
            ],
          ),
        ),
        if (onAll != null) ...[
          const SizedBox.square(dimension: AppMarket.mapButtonGap),
          DecoratedBox(
            decoration: ground,
            child: _button(context, AppGlyph.focus, 'Show all phones', onAll!),
          ),
        ],
      ],
    );
  }

  Widget _button(
    BuildContext context,
    AppGlyph glyph,
    String name,
    VoidCallback onTap,
  ) => Tooltip(
    message: name,
    excludeFromSemantics: true,
    child: AppPressable(
      onTap: onTap,
      semanticLabel: name,
      enforceMinTap: false,
      child: SizedBox.square(
        dimension: AppMarket.mapButton,
        child: Center(
          child: AppIcon(
            glyph,
            size: AppMarket.mapButtonIcon,
            color: context.market.mark,
          ),
        ),
      ),
    ),
  );
}
