import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/theme.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// One of the supplied drawings, painted in the palette that is live.
///
/// The SVG is the source rather than the PNG beside it: vector art stays
/// crisp at any size, and — more to the point — it can be recoloured, which a
/// flattened bitmap cannot. The PNGs stay in the bundle as the fallback for
/// anything that cannot render vectors.
///
/// Decorative by default. An illustration that restates the heading beneath
/// it is noise in a screen reader, so it is excluded from semantics unless a
/// caller says it carries meaning of its own.
/// ─────────────────────────────────────────────────────────────────────────────
class BrandIllustration extends StatelessWidget {
  /// The asset path, e.g. `assets/onboarding/onboarding_1_buy.svg`.
  final String asset;

  /// Only when the drawing says something the words around it do not.
  final String? semanticLabel;

  /// The artwork's own proportions: 340 × 380 for the onboarding set.
  final double aspectRatio;

  const BrandIllustration({
    super.key,
    required this.asset,
    this.semanticLabel,
    this.aspectRatio = 340 / 380,
  });

  @override
  Widget build(BuildContext context) {
    final picture = AspectRatio(
      aspectRatio: aspectRatio,
      child: SvgPicture.asset(
        asset,
        fit: BoxFit.contain,
        colorMapper: AppIllustrationColors(context.colors),
        // A blank box rather than the framework's error glyph: a missing
        // drawing should leave a gap in the layout, not a red cross in the
        // middle of a welcome screen.
        placeholderBuilder: (_) => const SizedBox.expand(),
      ),
    );

    return semanticLabel == null
        ? ExcludeSemantics(child: picture)
        : Semantics(
            label: semanticLabel,
            image: true,
            child: ExcludeSemantics(child: picture),
          );
  }
}
