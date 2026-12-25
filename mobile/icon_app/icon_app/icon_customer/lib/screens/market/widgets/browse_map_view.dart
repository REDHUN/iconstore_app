import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:dio/dio.dart';
import '../../../core/network_client.dart';

import '../../../common/widgets/marketplace_widgets.dart';
import '../../../core/colors/legacy_colors.dart';
import '../../../core/design.dart';
import '../../../core/format.dart';
import '../../../state/market_state.dart';

/// Interactive map view for Marketplace listings with phone-photo markers,
/// search-area action, and a bottom preview card when a marker is tapped.
class BrowseMapView extends StatefulWidget {
  final List<dynamic> items;
  final MarketState market;
  final bool loading;
  final ValueChanged<Map<String, dynamic>> onOpenListing;
  final Future<void> Function(LatLng center) onSearchArea;
  final double topOverlayPadding;

  const BrowseMapView({
    super.key,
    required this.items,
    required this.market,
    required this.loading,
    required this.onOpenListing,
    required this.onSearchArea,
    this.topOverlayPadding = 0,
  });

  @override
  State<BrowseMapView> createState() => _BrowseMapViewState();
}

class _BrowseMapViewState extends State<BrowseMapView> {
  GoogleMapController? _controller;
  int? _selectedId;
  bool _moved = false;
  LatLng? _cameraCenter;

  final Map<String, BitmapDescriptor> _markerIcons = {};
  final Set<String> _pendingIcons = {};

  List<Map<String, dynamic>> get _mappableItems {
    final out = <Map<String, dynamic>>[];
    for (final raw in widget.items) {
      final m = Map<String, dynamic>.from(raw as Map);
      if (m['lat'] is num && m['lng'] is num) {
        out.add(m);
      }
    }
    return out;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepareMarkerIcons());
  }

  @override
  void didUpdateWidget(covariant BrowseMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items) {
      _prepareMarkerIcons();
    }
  }

  String _compactPrice(Object? price) {
    if (price is! num) return '₹—';
    if (price >= 100000) {
      final l = price / 100000;
      return '₹${l == l.roundToDouble() ? l.toInt() : l.toStringAsFixed(1)}L';
    }
    if (price >= 1000) {
      final k = price / 1000;
      return '₹${k == k.roundToDouble() ? k.toInt() : k.toStringAsFixed(1)}k';
    }
    return '₹${price.toInt()}';
  }

  String _iconKey(
    int id,
    String? url,
    bool selected,
    bool inspected,
    String priceTag,
  ) => '$id|${url ?? ''}|$selected|$inspected|${selected ? priceTag : ''}';

  Future<void> _prepareMarkerIcons() async {
    if (!mounted) return;
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.5, 3.0);
    for (final item in _mappableItems) {
      final id = item['id'] as int;
      final url = item['image'] as String?;
      final inspected = item['is_inspected'] == true;
      final priceTag = _compactPrice(item['price']);
      for (final selected in [false, true]) {
        final key = _iconKey(id, url, selected, inspected, priceTag);
        if (_markerIcons.containsKey(key) || _pendingIcons.contains(key)) {
          continue;
        }
        _pendingIcons.add(key);
        (selected
                ? _buildPricePillMarkerIcon(priceTag: priceTag, dpr: dpr)
                : _buildPhoneMarkerIcon(
                    imageUrl: url,
                    inspected: inspected,
                    dpr: dpr,
                  ))
            .then((icon) {
              _pendingIcons.remove(key);
              if (!mounted || icon == null) return;
              setState(() => _markerIcons[key] = icon);
            });
      }
    }
  }

  Future<BitmapDescriptor?> _buildPricePillMarkerIcon({
    required String priceTag,
    required double dpr,
  }) async {
    final textPainter = TextPainter(
      text: TextSpan(
        text: priceTag,
        style: TextStyle(
          fontSize: 13 * dpr,
          fontWeight: FontWeight.w800,
          color: LegacyColors.white,
          letterSpacing: -0.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final hPad = 11.0 * dpr;
    final pillW = textPainter.width + hPad * 2;
    final pillH = 28.0 * dpr;
    final pointerH = 7.0 * dpr;
    final totalW = pillW + 4 * dpr;
    final totalH = pillH + pointerH + 4 * dpr;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final pillRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(2 * dpr, 1 * dpr, pillW, pillH),
      Radius.circular(pillH / 2),
    );

    final shadowPaint = Paint()
      ..color = LegacyColors.black.withValues(alpha: 0.28)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * dpr);
    canvas.drawRRect(pillRect.shift(Offset(0, 1.5 * dpr)), shadowPaint);

    final fillPaint = Paint()..color = LegacyColors.primary;
    final cx = totalW / 2;
    final pointerPath = Path()
      ..moveTo(cx - 5.5 * dpr, pillH)
      ..lineTo(cx, pillH + pointerH)
      ..lineTo(cx + 5.5 * dpr, pillH)
      ..close();
    canvas.drawPath(pointerPath, fillPaint);
    canvas.drawRRect(pillRect, fillPaint);

    textPainter.paint(
      canvas,
      Offset(2 * dpr + hPad, 1 * dpr + (pillH - textPainter.height) / 2),
    );

    final picture = recorder.endRecording();
    final rendered = await picture.toImage(totalW.ceil(), totalH.ceil());
    final byteData = await rendered.toByteData(format: ui.ImageByteFormat.png);
    rendered.dispose();
    if (byteData == null) return null;

    return BitmapDescriptor.bytes(
      Uint8List.view(byteData.buffer),
      imagePixelRatio: dpr,
    );
  }

  Future<BitmapDescriptor?> _buildPhoneMarkerIcon({
    required String? imageUrl,
    required bool inspected,
    required double dpr,
  }) async {
    ui.Image? photo;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      try {
        final resp = await networkClient
            .get<List<int>>(
              imageUrl,
              options: Options(responseType: ResponseType.bytes),
            )
            .timeout(const Duration(seconds: 6));
        final bytes = resp.data;
        if (resp.statusCode == 200 && bytes != null && bytes.isNotEmpty) {
          final codec = await ui.instantiateImageCodec(
            Uint8List.fromList(bytes),
            targetWidth: (56 * dpr).round(),
            targetHeight: (56 * dpr).round(),
          );
          final frame = await codec.getNextFrame();
          photo = frame.image;
        }
      } catch (_) {
        photo = null;
      }
    }

    final size = 54.0 * dpr;
    final pointerH = 9.0 * dpr;
    final totalW = size;
    final totalH = size + pointerH;
    final radius = size / 2;
    final center = Offset(radius, radius);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final ringColor = inspected ? LegacyColors.primary : LegacyColors.primary;

    // Subtle drop shadow
    final shadowPaint = Paint()
      ..color = LegacyColors.black.withValues(alpha: 0.25)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * dpr);
    canvas.drawCircle(
      center.translate(0, 1.5 * dpr),
      radius - 1.5 * dpr,
      shadowPaint,
    );

    // Bottom pointer triangle
    final pointerPath = Path()
      ..moveTo(center.dx - 7 * dpr, size - 6 * dpr)
      ..lineTo(center.dx, totalH - 1 * dpr)
      ..lineTo(center.dx + 7 * dpr, size - 6 * dpr)
      ..close();
    canvas.drawPath(pointerPath, Paint()..color = ringColor);

    // Outer ring
    canvas.drawCircle(center, radius - 1.5 * dpr, Paint()..color = ringColor);

    // Inner white border + photo circle
    final borderW = 2.5 * dpr;
    final innerR = radius - 1.5 * dpr - borderW;
    canvas.drawCircle(
      center,
      innerR + 1.0 * dpr,
      Paint()..color = LegacyColors.white,
    );
    final innerRect = Rect.fromCircle(
      center: center,
      radius: innerR - 1.0 * dpr,
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(innerRect));
    if (photo != null) {
      final src = Rect.fromLTWH(
        0,
        0,
        photo.width.toDouble(),
        photo.height.toDouble(),
      );
      canvas.drawImageRect(
        photo,
        src,
        innerRect,
        Paint()..filterQuality = FilterQuality.medium,
      );
      photo.dispose();
    } else {
      canvas.drawRect(innerRect, Paint()..color = LegacyColors.primarySoft);
      final iconPainter = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(Icons.smartphone_rounded.codePoint),
          style: TextStyle(
            fontSize: innerR * 1.15,
            fontFamily: Icons.smartphone_rounded.fontFamily,
            color: LegacyColors.primary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      iconPainter.paint(
        canvas,
        center - Offset(iconPainter.width / 2, iconPainter.height / 2),
      );
    }
    canvas.restore();

    final picture = recorder.endRecording();
    final rendered = await picture.toImage(totalW.ceil(), totalH.ceil());
    final byteData = await rendered.toByteData(format: ui.ImageByteFormat.png);
    rendered.dispose();
    if (byteData == null) return null;

    return BitmapDescriptor.bytes(
      Uint8List.view(byteData.buffer),
      imagePixelRatio: dpr,
    );
  }

  CameraPosition get _initialPosition {
    final p = widget.market.place;
    if (p != null) {
      return CameraPosition(target: LatLng(p.lat, p.lng), zoom: 11.8);
    }
    final mappable = _mappableItems;
    if (mappable.isNotEmpty) {
      final first = mappable.first;
      return CameraPosition(
        target: LatLng(
          (first['lat'] as num).toDouble(),
          (first['lng'] as num).toDouble(),
        ),
        zoom: 11.0,
      );
    }
    return const CameraPosition(target: LatLng(20.5937, 78.9629), zoom: 4.8);
  }

  Set<Marker> _buildMarkers(List<Map<String, dynamic>> mappable) {
    return mappable.map((item) {
      final id = item['id'] as int;
      final url = item['image'] as String?;
      final lat = (item['lat'] as num).toDouble();
      final lng = (item['lng'] as num).toDouble();
      final inspected = item['is_inspected'] == true;
      final selected = _selectedId == id;
      final priceTag = _compactPrice(item['price']);
      final key = _iconKey(id, url, selected, inspected, priceTag);

      return Marker(
        markerId: MarkerId('listing_$id'),
        position: LatLng(lat, lng),
        anchor: const Offset(0.5, 1.0),
        zIndexInt: selected ? 2 : (inspected ? 1 : 0),
        icon:
            _markerIcons[key] ??
            BitmapDescriptor.defaultMarkerWithHue(
              selected
                  ? BitmapDescriptor.hueAzure
                  : inspected
                  ? BitmapDescriptor.hueGreen
                  : BitmapDescriptor.hueOrange,
            ),
        onTap: () {
          setState(() => _selectedId = id);
        },
      );
    }).toSet();
  }

  Set<Circle> _buildCircles() {
    final p = widget.market.place;
    if (p == null) return const {};
    return {
      Circle(
        circleId: const CircleId('browse_scope'),
        center: LatLng(p.lat, p.lng),
        radius: widget.market.radiusKm * 1000,
        fillColor: LegacyColors.primary.withValues(alpha: 0.08),
        strokeColor: LegacyColors.primary.withValues(alpha: 0.35),
        strokeWidth: 2,
      ),
    };
  }

  Future<void> _fitAllMarkers(List<Map<String, dynamic>> mappable) async {
    final c = _controller;
    if (c == null || mappable.isEmpty) return;
    if (mappable.length == 1) {
      final m = mappable.first;
      await c.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng((m['lat'] as num).toDouble(), (m['lng'] as num).toDouble()),
          13.0,
        ),
      );
      return;
    }
    double minLat = 90, maxLat = -90, minLng = 180, maxLng = -180;
    for (final m in mappable) {
      final lat = (m['lat'] as num).toDouble();
      final lng = (m['lng'] as num).toDouble();
      minLat = math.min(minLat, lat);
      maxLat = math.max(maxLat, lat);
      minLng = math.min(minLng, lng);
      maxLng = math.max(maxLng, lng);
    }
    await c.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        60,
      ),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mappable = _mappableItems;
    Map<String, dynamic>? selectedItem;
    if (_selectedId != null) {
      for (final m in mappable) {
        if (m['id'] == _selectedId) {
          selectedItem = m;
          break;
        }
      }
    }

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: _initialPosition,
          markers: _buildMarkers(mappable),
          circles: _buildCircles(),
          myLocationEnabled: true,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          mapToolbarEnabled: false,
          onMapCreated: (c) => _controller = c,
          onTap: (_) {
            if (_selectedId != null) setState(() => _selectedId = null);
          },
          onCameraMove: (pos) {
            _cameraCenter = pos.target;
            if (!_moved) setState(() => _moved = true);
          },
        ),
        if (_moved && _cameraCenter != null)
          Positioned(
            top: widget.topOverlayPadding + 12,
            left: 0,
            right: 0,
            child: Center(
              child: Material(
                color: LegacyColors.primary,
                elevation: 3,
                borderRadius: BorderRadius.circular(IconRadius.pill),
                child: InkWell(
                  borderRadius: BorderRadius.circular(IconRadius.pill),
                  onTap: widget.loading
                      ? null
                      : () async {
                          final center = _cameraCenter!;
                          setState(() => _moved = false);
                          await widget.onSearchArea(center);
                        },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.loading)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: LegacyColors.accent,
                            ),
                          )
                        else
                          const Icon(
                            Icons.refresh_rounded,
                            size: 16,
                            color: LegacyColors.white,
                          ),
                        const SizedBox(width: 6),
                        const Text(
                          'Search this area',
                          style: TextStyle(
                            color: LegacyColors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          right: 14,
          bottom: selectedItem != null ? 210 : 62,
          child: Column(
            children: [
              Material(
                color: LegacyColors.white,
                elevation: 3,
                shadowColor: LegacyColors.shadowSubtle,
                borderRadius: BorderRadius.circular(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(14),
                      ),
                      onTap: () =>
                          _controller?.animateCamera(CameraUpdate.zoomIn()),
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          Icons.add_rounded,
                          size: 20,
                          color: LegacyColors.primary,
                        ),
                      ),
                    ),
                    Container(
                      width: 24,
                      height: 1,
                      color: LegacyColors.divider,
                    ),
                    InkWell(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(14),
                      ),
                      onTap: () =>
                          _controller?.animateCamera(CameraUpdate.zoomOut()),
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          Icons.remove_rounded,
                          size: 20,
                          color: LegacyColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (mappable.isNotEmpty) ...[
                const SizedBox(height: 10),
                _MapIconButton(
                  icon: Icons.near_me_outlined,
                  tooltip: 'Fit all pins',
                  onTap: () => _fitAllMarkers(mappable),
                ),
              ],
            ],
          ),
        ),
        Positioned(
          left: 14,
          right: 14,
          bottom: 14,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: LegacyColors.white.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(IconRadius.pill),
                  border: Border.all(color: LegacyColors.border),
                  boxShadow: const [
                    BoxShadow(
                      color: LegacyColors.shadowSubtle,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: LegacyColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '${mappable.length} ${mappable.length == 1 ? 'phone' : 'phones'} in this area',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: LegacyColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (selectedItem != null) ...[
                const SizedBox(height: 8),
                _MapListingPreview(
                  listing: selectedItem,
                  onTap: () => widget.onOpenListing(selectedItem!),
                  onClose: () => setState(() => _selectedId = null),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MapIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _MapIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: LegacyColors.white,
      elevation: 2,
      shape: const CircleBorder(side: BorderSide(color: LegacyColors.border)),
      child: IconButton(
        icon: Icon(icon, size: 20, color: LegacyColors.primary),
        tooltip: tooltip,
        onPressed: onTap,
      ),
    );
  }
}

class _MapListingPreview extends StatelessWidget {
  final Map<String, dynamic> listing;
  final VoidCallback onTap;
  final VoidCallback onClose;

  const _MapListingPreview({
    required this.listing,
    required this.onTap,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final id = listing['id'] as int;
    final inspected = listing['is_inspected'] == true;
    final storage =
        listing['storage'] != null && '${listing['storage']}'.isNotEmpty
        ? '${listing['storage']}'
        : null;
    final condition = listing['condition_label'] != null
        ? '${listing['condition_label']}'
        : null;
    final subSpecs = [storage, condition].whereType<String>().join(' · ');
    final published = timeAgo(listing['published_at'] as String?);
    final directions = marketplaceDirectionsUri(listing);

    return Material(
      color: LegacyColors.white,
      elevation: 6,
      shadowColor: LegacyColors.shadowSubtle,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 90,
                height: 98,
                child: ListingPhoto(
                  listing['image'] as String?,
                  radius: const BorderRadius.all(Radius.circular(14)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          inr(listing['price'] as num?),
                          style: const TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                            color: LegacyColors.textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (inspected) ...[
                          const SizedBox(width: 6),
                          const InspectedBadge(),
                        ],
                        const Spacer(),
                        SaveHeart(id),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${listing['title']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: LegacyColors.textPrimary,
                      ),
                    ),
                    if (subSpecs.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subSpecs,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: LegacyColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.place_outlined,
                          size: 12,
                          color: LegacyColors.textSecondary,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '${listing['city']}${marketplaceDistanceText(listing['distance_km']) ?? ''} · $published',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: LegacyColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        // Directions, not chat. The button used to say "Chat"
                        // and open the listing like the one beside it, so the
                        // card offered the same action twice under two names
                        // and promised a messaging feature the app does not
                        // have. Where the listing is, is the thing a buyer
                        // standing on a map actually wants next.
                        if (directions != null) ...[
                          Expanded(
                            child: SizedBox(
                              height: 34,
                              child: FilledButton.icon(
                                onPressed: () =>
                                    openMarketplaceDirections(context, listing),
                                icon: const Icon(
                                  Icons.directions_outlined,
                                  size: 14,
                                ),
                                label: const Text(
                                  'Directions',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: LegacyColors.primary,
                                  foregroundColor: LegacyColors.white,
                                  padding: EdgeInsets.zero,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        // A listing with no place on it gets one full-width
                        // button rather than a dead one beside a live one.
                        Expanded(
                          child: SizedBox(
                            height: 34,
                            child: TextButton(
                              onPressed: onTap,
                              style: TextButton.styleFrom(
                                backgroundColor: LegacyColors.fill,
                                foregroundColor: LegacyColors.textPrimary,
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              child: const Text(
                                'View',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
