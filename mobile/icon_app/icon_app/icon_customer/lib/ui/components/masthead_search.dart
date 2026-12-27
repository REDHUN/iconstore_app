import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_glyph.dart';
import 'app_pressable.dart';
import 'fit_labels.dart';
import 'motion_glyph.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The search box on the navy masthead: one dark glass pill holding the search,
/// the microphone and the filters.
///
/// It looks like a field and is three buttons. Nothing is typed here; tapping it
/// opens the search page. The three are siblings rather than two buttons inside
/// a third, so a screen reader finds all of them.
///
/// Draw it inside [InverseColors] or [HeaderColors]. [SearchField] is the white one that can be
/// typed in, for every other page.
/// ─────────────────────────────────────────────────────────────────────────────
class MastheadSearch extends StatelessWidget {
  final VoidCallback onTap;
  final VoidCallback onVoice;
  final VoidCallback onFilter;

  const MastheadSearch({
    super.key,
    required this.onTap,
    required this.onVoice,
    required this.onFilter,
  });

  /// What it says, and what it says where that does not fit. A shorter hint
  /// reads better than the long one ending in dots.
  static const hint = 'Search phones, brands, models';
  static const _shorter = ['Search phones, brands', 'Search phones', 'Search'];

  static double heightOf(BuildContext context) =>
      AppSize.control * AppMasthead.scaleOf(context);

  @override
  Widget build(BuildContext context) {
    final masthead = context.masthead;

    // Not a Container: that would hold its child inside the border and take two
    // pixels off the height every one of these can be tapped at.
    return DecoratedBox(
      decoration: BoxDecoration(
        color: masthead.field,
        borderRadius: AppRadius.chipR,
        border: Border.all(color: masthead.fieldEdge, width: AppSize.hairline),
      ),
      child: SizedBox(
        height: heightOf(context),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: AppMasthead.maxTextScale,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AppPressable(
                  onTap: onTap,
                  semanticLabel: hint,
                  child: Row(
                    children: [
                      const SizedBox(width: AppSpacing.s16),
                      AppIcon(
                        AppGlyph.search,
                        size: AppSize.icon,
                        color: masthead.mark,
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final style = context.text.bodySmall.copyWith(
                              color: masthead.fieldText,
                            );
                            final scaler = MediaQuery.textScalerOf(context);
                            return Text(
                              [hint, ..._shorter].firstWhere(
                                (h) =>
                                    labelWidth(context, h, style, scaler) <=
                                    box.maxWidth,
                                orElse: () => _shorter.last,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: style,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              MotionGlyphButton(
                motion: GlyphMotion.mic,
                semanticLabel: 'Search by voice',
                size: AppSize.icon,
                color: masthead.mark,
                onPressed: onVoice,
              ),
              Center(
                child: SizedBox(
                  height: AppSize.icon,
                  width: AppSize.hairline,
                  child: ColoredBox(color: masthead.fieldRule),
                ),
              ),
              AppPressable(
                onTap: onFilter,
                semanticLabel: 'Filters',
                child: Center(
                  widthFactor: 1,
                  child: AppIcon(
                    AppGlyph.filters,
                    size: AppSize.icon,
                    color: masthead.mark,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
            ],
          ),
        ),
      ),
    );
  }
}
