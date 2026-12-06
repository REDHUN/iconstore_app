import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/colors/app_colors.dart';
import '../../../core/motion.dart';

/// Metres covered by one logical pixel at this zoom and latitude.
double mapMetresPerPixel(double lat, double zoom) =>
    156543.03392 * math.cos(lat * math.pi / 180) / math.pow(2, zoom);

/// Fraction of the map's shorter side covered by the radius ring.
const mapRingFraction = 0.46;

/// Zoom level fitting a [radiusKm] ring inside [mapRingFraction] of [viewportShortSide].
double mapFitZoom({
  required double radiusKm,
  required double lat,
  required double viewportShortSide,
}) {
  final wanted = math.max(viewportShortSide * mapRingFraction, 1.0);
  final metresPerPixel = radiusKm * 2000 / wanted;
  final zoom =
      math.log(156543.03392 * math.cos(lat * math.pi / 180) / metresPerPixel) /
      math.ln2;
  return zoom.clamp(2.5, 16.0);
}

/// Fixed crosshair + radius ring drawn over the map centre.
class CentreTarget extends StatelessWidget {
  final ValueListenable<CameraPosition> camera;
  final ValueListenable<bool> moving;
  final double? radiusKm;

  const CentreTarget({
    super.key,
    required this.camera,
    required this.moving,
    this.radiusKm,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<CameraPosition>(
      valueListenable: camera,
      builder: (context, pos, _) {
        final km = radiusKm;
        final diameter = km == null
            ? 0.0
            : 2 * km * 1000 / mapMetresPerPixel(pos.target.latitude, pos.zoom);

        return Stack(
          alignment: Alignment.center,
          children: [
            if (diameter > 0)
              SizedBox(
                width: diameter,
                height: diameter,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.headerGreen.withValues(alpha: 0.12),
                    border: Border.all(color: AppColors.headerGreen, width: 2),
                  ),
                ),
              ),
            ValueListenableBuilder<bool>(
              valueListenable: moving,
              builder: (context, lifted, _) => CrosshairPin(lifted: lifted),
            ),
          ],
        );
      },
    );
  }
}

/// Pin at the map centre that lifts above its dot shadow while panning.
class CrosshairPin extends StatelessWidget {
  final bool lifted;

  const CrosshairPin({super.key, required this.lifted});

  @override
  Widget build(BuildContext context) {
    final duration = motionOf(context, Motion.micro);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedSlide(
          offset: Offset(0, lifted ? -0.22 : 0),
          duration: duration,
          curve: Motion.enter,
          child: const Icon(
            Icons.place,
            size: 42,
            color: AppColors.headerGreen,
          ),
        ),
        AnimatedScale(
          scale: lifted ? 1 : 0.6,
          duration: duration,
          child: Container(
            width: 9,
            height: 9,
            margin: const EdgeInsets.only(top: 1),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.shadowPin,
            ),
          ),
        ),
        const SizedBox(height: 42),
      ],
    );
  }
}
