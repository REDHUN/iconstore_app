import 'package:flutter/material.dart';

import '../../../theme/theme.dart';

/// The back of a phone, standing on a step of Shop by Budget: more cameras and
/// a deeper colour as the price goes up.
///
/// No particular phone, on purpose. A price range is not one model, and a
/// picture of a real one would promise that it can be had for that amount.
/// Drawn rather than loaded, so it is sharp on every screen and never missing.
class BudgetPhone extends StatelessWidget {
  final DrawnPhone colors;
  final int cameras;

  /// Whether the cameras sit on a raised plate.
  final bool island;

  const BudgetPhone({
    super.key,
    required this.colors,
    required this.cameras,
    required this.island,
  });

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: AppHome.stepPhone,
      painter: _BudgetPhonePainter(colors, cameras, island),
    ),
  );
}

class _BudgetPhonePainter extends CustomPainter {
  final DrawnPhone colors;
  final int cameras;
  final bool island;

  const _BudgetPhonePainter(this.colors, this.cameras, this.island);

  // Everything below is measured on a phone of [AppHome.stepPhone].
  static const _corner = Radius.circular(8.5);
  static const _lens = 4.6;
  static const _firstLens = Offset(13.5, 14);
  static const _lensStep = 15.5;

  @override
  void paint(Canvas canvas, Size size) {
    const drawn = AppHome.stepPhone;
    canvas.scale(size.width / drawn.width, size.height / drawn.height);
    final box = Offset.zero & drawn;
    final body = RRect.fromRectAndRadius(box, _corner);

    // The two buttons on the side, half behind the body.
    final edge = Paint()..color = colors.edge;
    for (final (top, bottom) in const [(28.0, 39.0), (43.0, 60.0)]) {
      canvas.drawRRect(
        RRect.fromLTRBR(
          drawn.width - 1,
          top,
          drawn.width + 1.2,
          bottom,
          const Radius.circular(0.8),
        ),
        edge,
      );
    }

    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.light, colors.dark],
        ).createShader(box),
    );

    // One slanted band of light, soft on both sides.
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(27 / 25 - 1, 6.5 / 52 - 1),
          end: Alignment(43 / 25 - 1, 10.3 / 52 - 1),
          colors: [
            AppPalette.phoneShine.withValues(alpha: 0),
            AppPalette.phoneShine,
            AppPalette.phoneShine.withValues(alpha: 0),
          ],
        ).createShader(box),
    );

    // The frame, and the light it catches just inside.
    canvas.drawRRect(
      body.deflate(0.4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = colors.edge,
    );
    canvas.drawRRect(
      body.deflate(1.2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = AppPalette.phoneShine,
    );

    if (island) {
      final plate = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: _firstLens + Offset(0, _lensStep * (cameras - 1) / 2),
          width: 16,
          height: 18 + _lensStep * (cameras - 1),
        ),
        const Radius.circular(8),
      );
      canvas.drawRRect(
        plate,
        Paint()..color = colors.dark.withValues(alpha: 0.45),
      );
      canvas.drawRRect(
        plate,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5
          ..color = AppPalette.phoneShine,
      );
    }
    for (var i = 0; i < cameras; i++) {
      final at = _firstLens + Offset(0, _lensStep * i);
      canvas.drawCircle(at, _lens + 0.9, Paint()..color = AppPalette.phoneRing);
      canvas.drawCircle(at, _lens, Paint()..color = AppPalette.phoneLens);
      canvas.drawCircle(
        at - const Offset(1, 1),
        1.7,
        Paint()..color = AppPalette.phoneLensLight,
      );
    }
    canvas.drawCircle(
      const Offset(27, 12),
      1.7,
      Paint()..color = AppPalette.phoneFlash,
    );
  }

  @override
  bool shouldRepaint(_BudgetPhonePainter old) =>
      old.colors != colors || old.cameras != cameras || old.island != island;
}
