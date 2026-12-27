import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/fit_labels.dart';

/// The search of Select Brand and Select Model, and of the pages that sell a
/// phone. It is always open.
class RepairSearch extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmitted;
  final VoidCallback onClear;

  /// How high it is, and whether it stands out with a shadow and not with a line.
  final double height;
  final bool raised;

  const RepairSearch({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
    this.onSubmitted,
    this.height = AppRepair.search,
    this.raised = false,
  });

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: AppMasthead.maxTextScale,
    child: Builder(
      builder: (context) {
        final style = AppMarket.typed(context.text);
        final scaler = MediaQuery.textScalerOf(context);
        final height =
            this.height * (scaler.scale(style.fontSize!) / style.fontSize!);
        final pad = EdgeInsets.symmetric(
          vertical: (height - AppMarket.line(style, scaler)) / 2,
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: AppRadius.chipR,
            border: raised
                ? null
                : Border.all(
                    color: context.market.fieldEdge,
                    width: AppSize.hairline,
                  ),
            boxShadow: raised ? context.market.cardShadow : null,
          ),
          child: SizedBox(
            height: height,
            child: Row(
              children: [
                const SizedBox(width: AppRepair.searchPad),
                AppIcon(
                  AppGlyph.search,
                  size: AppRepair.searchIcon,
                  color: context.market.mark,
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => TextField(
                      controller: controller,
                      onChanged: onChanged,
                      onSubmitted: (_) => onSubmitted?.call(),
                      textInputAction: TextInputAction.search,
                      style: style,
                      cursorColor: context.market.mark,
                      decoration: InputDecoration(
                        hintText: hint,
                        hintMaxLines: 1,
                        hintStyle: _hint(context, box.maxWidth),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        filled: false,
                        // The whole height takes the tap, not only the words.
                        contentPadding: pad,
                      ),
                    ),
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: controller,
                  builder: (context, typed, _) => typed.text.isEmpty
                      ? const SizedBox(width: AppRepair.searchPad)
                      : AppPressable(
                          onTap: onClear,
                          semanticLabel: 'Clear search',
                          child: Center(
                            widthFactor: 1,
                            heightFactor: 1,
                            child: AppIcon(
                              AppGlyph.close,
                              size: AppRepair.searchIcon,
                              color: context.market.quiet,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  /// Whole on its one line, a little smaller where the phone's text size would
  /// cut it.
  TextStyle _hint(BuildContext context, double room) {
    final style = AppMarket.hint(context.text);
    final scaler = MediaQuery.textScalerOf(context);
    final fit = fitLabels(context, labels: [hint], style: style, room: room);
    return style.copyWith(
      fontSize:
          style.fontSize! *
          fit.scale(style.fontSize!) /
          scaler.scale(style.fontSize!),
    );
  }
}
