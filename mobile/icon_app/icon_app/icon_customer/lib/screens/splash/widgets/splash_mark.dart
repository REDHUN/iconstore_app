import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// The logo drawing itself, with STORE under it.
///
/// It follows [progress] and has no clock of its own, so it plays once and then
/// rests on its last picture. A file that is ready late is not waited for: the
/// drawing comes in where it would have been by then.
///
/// With [still], and when the file cannot be read, it is the finished logo.
class SplashMark extends StatefulWidget {
  static const animation = 'assets/lottie/splash_logo.json';
  static const picture = 'assets/branding/splash_logo_still.png';

  final Animation<double> progress;
  final bool still;

  const SplashMark({super.key, required this.progress, required this.still});

  @override
  State<SplashMark> createState() => _SplashMarkState();
}

class _SplashMarkState extends State<SplashMark> {
  LottieComposition? _drawing;
  bool _asked = false;
  bool _broken = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked || widget.still) return;
    _asked = true;
    unawaited(_load(DefaultAssetBundle.of(context)));
  }

  Future<void> _load(AssetBundle files) async {
    LottieComposition? drawing;
    try {
      drawing = await LottieComposition.fromByteData(
        await files.load(SplashMark.animation),
      );
      // A file can be read and have nothing in it.
      if (drawing.layers.isEmpty) drawing = null;
    } catch (e) {
      if (kDebugMode) debugPrint('Splash animation left out: $e');
    }
    if (!mounted) return;
    setState(() {
      _drawing = drawing;
      _broken = drawing == null;
    });
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'iCON Store',
    image: true,
    child: ExcludeSemantics(
      child: widget.still || _broken
          ? Image.asset(
              SplashMark.picture,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            )
          : Lottie(composition: _drawing, controller: widget.progress),
    ),
  );
}
