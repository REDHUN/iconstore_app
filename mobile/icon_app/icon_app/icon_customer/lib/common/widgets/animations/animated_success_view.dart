import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/motion.dart';
import '../../../theme/theme.dart';
import 'animated_button.dart';
import 'animated_illustration.dart';

/// A checkmark that draws itself, inside a circle that pops.
///
/// Pure [CustomPainter] — no animation file to ship, and it scales to any
/// size without blurring.
class SuccessCheck extends StatefulWidget {
  final double size;

  /// The accent, and the main colour drawn into it, unless given.
  final Color? circle;
  final Color? stroke;

  /// Plays again whenever this changes.
  final Object? playKey;

  const SuccessCheck({
    super.key,
    this.size = 92,
    this.circle,
    this.stroke,
    this.playKey,
  });

  @override
  State<SuccessCheck> createState() => _SuccessCheckState();
}

class _SuccessCheckState extends State<SuccessCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: Motion.success)..forward();
  }

  @override
  void didUpdateWidget(covariant SuccessCheck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playKey != oldWidget.playKey) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reducedMotion(context)) _c.value = 1;
    final colors = context.colors;
    final circle = widget.circle ?? colors.accent;
    final stroke = widget.stroke ?? colors.mainOn(circle);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          size: Size.square(widget.size),
          painter: _CheckPainter(
            // The circle pops first, the tick is drawn into it.
            pop: Curves.easeOutBack.transform(
              (_c.value / 0.45).clamp(0.0, 1.0),
            ),
            draw: Curves.easeOutCubic.transform(
              ((_c.value - 0.3) / 0.5).clamp(0.0, 1.0),
            ),
            circle: circle,
            stroke: stroke,
          ),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  final double pop;
  final double draw;
  final Color circle;
  final Color stroke;

  _CheckPainter({
    required this.pop,
    required this.draw,
    required this.circle,
    required this.stroke,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 * pop.clamp(0.0, 1.2);
    if (r <= 0) return;
    canvas.drawCircle(c, r, Paint()..color = circle);

    if (draw <= 0) return;
    final w = size.width;
    final path = Path()
      ..moveTo(w * 0.29, w * 0.52)
      ..lineTo(w * 0.44, w * 0.67)
      ..lineTo(w * 0.72, w * 0.36);

    // Draw only the leading `draw` fraction of the tick.
    final metrics = path.computeMetrics().toList();
    final total = metrics.fold<double>(0, (sum, m) => sum + m.length);
    final target = total * draw;
    final partial = Path();
    var used = 0.0;
    for (final m in metrics) {
      final take = (target - used).clamp(0.0, m.length);
      if (take > 0) partial.addPath(m.extractPath(0, take), Offset.zero);
      used += m.length;
      if (used >= target) break;
    }
    canvas.drawPath(
      partial,
      Paint()
        ..color = stroke
        ..strokeWidth = w * 0.085
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.pop != pop || old.draw != draw;
}

/// A short burst of brand-coloured confetti. Deliberately subtle: twenty-odd
/// pieces, one second, no loop.
class Confetti extends StatefulWidget {
  final Object? playKey;
  final int pieces;

  const Confetti({super.key, this.playKey, this.pieces = 26});

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final List<_Piece> _pieces = _build();

  @override
  void initState() {
    super.initState();
    // Eager, because build() returns early under reduced motion.
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();
  }

  List<_Piece> _build() {
    final rnd = math.Random(7);
    final colors = [
      context.colors.accent,
      context.colors.actionPrimary,
      context.colors.accent,
      context.colors.accent,
    ];
    return List.generate(widget.pieces, (i) {
      return _Piece(
        x: rnd.nextDouble(),
        delay: rnd.nextDouble() * 0.25,
        drift: (rnd.nextDouble() - 0.5) * 0.3,
        spin: (rnd.nextDouble() - 0.5) * 8,
        size: 5 + rnd.nextDouble() * 6,
        color: colors[i % colors.length],
      );
    });
  }

  @override
  void didUpdateWidget(covariant Confetti oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playKey != oldWidget.playKey) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reducedMotion(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) =>
              CustomPaint(painter: _ConfettiPainter(_pieces, _c.value)),
        ),
      ),
    );
  }
}

class _Piece {
  final double x, delay, drift, spin, size;
  final Color color;

  const _Piece({
    required this.x,
    required this.delay,
    required this.drift,
    required this.spin,
    required this.size,
    required this.color,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_Piece> pieces;
  final double t;

  _ConfettiPainter(this.pieces, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in pieces) {
      final local = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final y = Curves.easeInQuad.transform(local) * size.height * 1.05;
      final x = size.width * (p.x + p.drift * local);
      final fade = (1 - local * local).clamp(0.0, 1.0);

      canvas.save();
      canvas.translate(x, y - size.height * 0.1);
      canvas.rotate(p.spin * local);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 1.7,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = p.color.withValues(alpha: fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// What was confirmed, which picks the illustration.
enum SuccessKind { order, listing, repair, generic }

const _success = 'assets/illustrations/success';
const _props = 'assets/illustrations/props';

/// A full confirmation screen: illustration, drawn tick, a short summary and
/// the obvious next step.
///
/// Show it only once the backend has confirmed — it is a statement of fact,
/// not an optimistic guess.
class AnimatedSuccessView extends StatelessWidget {
  final SuccessKind kind;
  final String title;
  final String message;

  /// Label/value pairs rendered as a summary card. Optional.
  final List<(String, String)> summary;

  final String primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const AnimatedSuccessView({
    super.key,
    required this.kind,
    required this.title,
    required this.message,
    this.summary = const [],
    required this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  String get _asset => switch (kind) {
    SuccessKind.order => '$_success/order_success.svg',
    SuccessKind.listing => '$_success/listing_success.svg',
    SuccessKind.repair => '$_success/repair_success.svg',
    SuccessKind.generic => '$_success/order_success.svg',
  };

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: context.colors.pageGround,
        body: Stack(
          children: [
            const Positioned.fill(child: Confetti()),
            SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(28, 26, 28, 10),
                      child: Column(
                        children: [
                          SizedBox(
                            width: 240,
                            child: AnimatedIllustration(
                              aspectRatio: 1.1,
                              layers: [
                                IllustrationLayer(
                                  _asset,
                                  widthFactor: 0.94,
                                  entrance: LayerEntrance.rise,
                                  loop: LayerLoop.float,
                                  amplitude: 0.015,
                                ),
                                const IllustrationLayer(
                                  '$_props/prop_spark_lime.svg',
                                  center: Offset(0.16, 0.22),
                                  widthFactor: 0.1,
                                  entrance: LayerEntrance.scale,
                                  loop: LayerLoop.drift,
                                  delay: 0.45,
                                ),
                                const IllustrationLayer(
                                  '$_props/prop_spark_orange.svg',
                                  center: Offset(0.86, 0.3),
                                  widthFactor: 0.08,
                                  entrance: LayerEntrance.scale,
                                  loop: LayerLoop.drift,
                                  delay: 0.6,
                                  phase: 0.4,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.7,
                              color: context.colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            message,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14.5,
                              height: 1.5,
                              color: context.colors.textSecondary,
                            ),
                          ),
                          if (summary.isNotEmpty) ...[
                            const SizedBox(height: 22),
                            _SummaryCard(rows: summary),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 6, 24, 18),
                    child: Column(
                      children: [
                        BrandButton(label: primaryLabel, onPressed: onPrimary),
                        if (secondaryLabel != null) ...[
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: onSecondary,
                            child: Text(
                              secondaryLabel!,
                              style: TextStyle(
                                color: context.colors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final List<(String, String)> rows;

  const _SummaryCard({required this.rows});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: context.colors.borderHairline),
    ),
    child: Column(
      children: [
        for (var i = 0; i < rows.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: BoxDecoration(
              border: i == rows.length - 1
                  ? null
                  : Border(
                      bottom: BorderSide(color: context.colors.borderHairline),
                    ),
            ),
            child: Row(
              children: [
                Text(
                  rows[i].$1,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.textSecondary,
                  ),
                ),
                const Spacer(),
                Flexible(
                  child: Text(
                    rows[i].$2,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: context.colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// The compact confirmation used inside sheets and dialogs: a tick that draws
/// itself above one line of text.
class SuccessPulse extends StatelessWidget {
  final String label;
  final Object? playKey;

  const SuccessPulse({super.key, required this.label, this.playKey});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SuccessCheck(size: 64, playKey: playKey),
      const SizedBox(height: 12),
      Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: context.colors.textPrimary,
        ),
      ),
    ],
  );
}
