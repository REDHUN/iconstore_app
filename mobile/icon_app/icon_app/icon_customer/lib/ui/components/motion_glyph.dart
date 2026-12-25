import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../theme/theme.dart';
import 'app_buttons.dart';
import 'app_glyph.dart';
import 'app_pressable.dart';

/// The three icons that move once when tapped.
enum GlyphMotion {
  bell('icon_bell', AppGlyph.bell, ['Bell', 'Clapper']),
  bag('icon_bag', AppGlyph.bag, ['Bag', 'Handle']),
  mic('icon_mic', AppGlyph.mic, ['Microphone']);

  const GlyphMotion(this._file, this.glyph, this.inkLayers);

  final String _file;
  final AppGlyph glyph;

  /// The layers drawn in the icon's own ink. The files draw them white for the
  /// navy header; naming them lets the same file play on a white page. Whatever
  /// is not listed here is the orange part, and stays orange.
  final List<String> inkLayers;

  String get asset => 'assets/lottie/$_file.json';
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A plain icon with no circle round it, which moves once when it is tapped.
///
/// The still icon is always drawn, and the movement is laid over it. If the
/// animation is missing, has not loaded yet, or is switched off by the phone's
/// reduced-motion setting, what is left is a working button with an icon in it.
///
/// The drawing is [size]; the tap area is never less than [AppSize.minTap].
/// ─────────────────────────────────────────────────────────────────────────────
class MotionGlyphButton extends StatefulWidget {
  final GlyphMotion motion;
  final String semanticLabel;
  final VoidCallback? onPressed;

  /// A badge count. Zero or null draws no badge.
  final int? count;

  /// An unnumbered mark, for "there is something new here".
  final bool dot;

  final double size;
  final Color? color;

  const MotionGlyphButton({
    super.key,
    required this.motion,
    required this.semanticLabel,
    this.onPressed,
    this.count,
    this.dot = false,
    this.size = AppSize.iconLg,
    this.color,
  });

  @override
  State<MotionGlyphButton> createState() => _MotionGlyphButtonState();
}

class _MotionGlyphButtonState extends State<MotionGlyphButton>
    with SingleTickerProviderStateMixin {
  /// The animations are drawn on a 44 board round a 24 icon.
  static const _board = 44 / 24;

  late final AnimationController _play = AnimationController(vsync: this)
    ..addStatusListener((_) => setState(() {}));

  @override
  void dispose() {
    _play.dispose();
    super.dispose();
  }

  void _tap() {
    if (_play.duration != null && AppMotion.loopsEnabled(context)) {
      _play.forward(from: 0);
    }
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final ink = widget.color ?? context.colors.textPrimary;
    final board = widget.size * _board;
    final inset = (board - widget.size) / 2;

    return AppPressable(
      onTap: widget.onPressed == null ? null : _tap,
      semanticLabel: widget.semanticLabel,
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: SizedBox.square(
          dimension: widget.size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AppIcon(widget.motion.glyph, size: widget.size, color: ink),
              Positioned(
                left: -inset,
                top: -inset,
                width: board,
                height: board,
                child: Visibility(
                  // Kept while hidden, so the file is ready before the first
                  // tap rather than starting to load on it.
                  visible: _play.isAnimating,
                  maintainState: true,
                  maintainAnimation: true,
                  maintainSize: true,
                  child: Lottie.asset(
                    widget.motion.asset,
                    controller: _play,
                    onLoaded: (c) => _play.duration = c.duration,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    delegates: LottieDelegates(
                      values: [
                        for (final layer in widget.motion.inkLayers)
                          ValueDelegate.strokeColor([layer, '**'], value: ink),
                      ],
                    ),
                  ),
                ),
              ),
              if ((widget.count ?? 0) > 0)
                Positioned(
                  top: -AppSpacing.s8,
                  right: -AppSpacing.s8,
                  child: CountBadge(count: widget.count!),
                )
              else if (widget.dot)
                const Positioned(top: 0, right: 0, child: NewDot()),
            ],
          ),
        ),
      ),
    );
  }
}
