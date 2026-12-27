import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/fit_labels.dart';
import '../../repair_landing/widgets/repair_phone_photo.dart';
import '../../sell_start/widgets/sell_radio.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The phone being sold, kept in view while its storage is chosen.
///
/// "Change model" is here rather than only in the back arrow, because a seller who
/// picked the wrong phone should not have to guess that going back is how they fix
/// it.
/// ─────────────────────────────────────────────────────────────────────────────
class SellVariantHeader extends StatelessWidget {
  final Map<String, dynamic> model;
  final VoidCallback onChange;

  const SellVariantHeader({
    super.key,
    required this.model,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final style = AppSell.sellingName(context.text);
      final beside =
          box.maxWidth - AppSell.phoneCardPad - AppSell.sellingWordsEnd;
      final over =
          beside < AppSell.sellingWordsLeast ||
          MediaQuery.textScalerOf(context).scale(style.fontSize!) /
                  style.fontSize! >
              AppSell.roomyScale;
      return _card(context, style, roomy: over);
    },
  );

  /// With [roomy] the photo is smaller and stands over the name.
  Widget _card(BuildContext context, TextStyle style, {required bool roomy}) {
    final photo = roomy ? AppSell.sellingSmall : AppSell.selling;
    final part = photo / AppSell.selling;
    final ground = AppSell.sellingGround * part;

    return Container(
      constraints: const BoxConstraints(minHeight: AppSell.phoneCard),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppSell.cardR,
        boxShadow: context.market.cardShadow,
      ),
      child: Stack(
        children: [
          Positioned(
            right: AppSell.sellingMiddle * part - ground / 2,
            top: roomy ? 0 : (AppSell.phoneCard - ground) / 2,
            width: ground,
            height: ground,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppSell.photoGround(context.colors),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: SizedBox(
                  height: photo,
                  child: RepairPhonePhoto(model['image']?.toString()),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSell.phoneCardPad,
              roomy ? 0 : AppSell.phoneCardPad,
              roomy ? AppSell.phoneCardPad : AppSell.sellingWordsEnd,
              AppSell.phoneCardPad / 2,
            ),
            child: _words(context, style, over: roomy ? ground : null),
          ),
        ],
      ),
    );
  }

  /// With [over], the photo stands over the name, and the first words beside it.
  Widget _words(
    BuildContext context,
    TextStyle style, {
    required double? over,
  }) {
    final name = '${model['display_name']}';
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: over != null
            ? 0
            : AppSell.phoneCard -
                  AppSell.phoneCardPad -
                  AppSell.phoneCardPad / 2,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: over,
            alignment: over == null ? null : Alignment.centerLeft,
            child: Text('Selling', style: AppSell.sellingWords(context.text)),
          ),
          const SizedBox(height: AppSell.sellingNameTop),
          LayoutBuilder(
            builder: (context, box) {
              final shown = fitWhole(
                context,
                name,
                style,
                width: box.maxWidth,
                lines: AppSell.sellingNameLines,
                least: AppSell.sellingNameLeast,
              );
              return SizedBox(
                // Lines of about the same length: "Apple" over "iPhone 16e".
                width: evenWidth(
                  context,
                  shown.words,
                  style,
                  width: box.maxWidth,
                  scaler: shown.scaler,
                ).ceilToDouble().clamp(0, box.maxWidth),
                child: Text(
                  shown.words,
                  semanticsLabel: name,
                  textScaler: shown.scaler,
                  style: style,
                ),
              );
            },
          ),
          // A button by itself, and not the whole card.
          Semantics(
            container: true,
            child: AppPressable(
              onTap: onChange,
              semanticLabel: 'Change model',
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  'Change model',
                  style: AppSell.change(
                    context.text,
                    AppRepair.change(context.colors),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One storage option, with what it can fetch.
class SellVariantTile extends StatelessWidget {
  final Map<String, dynamic> variant;
  final bool selected;
  final VoidCallback onTap;

  const SellVariantTile({
    super.key,
    required this.variant,
    required this.onTap,
    this.selected = false,
  });

  /// The storage this option names, for the button that continues with it.
  static String labelOf(Map<String, dynamic> variant) {
    final storage = '${variant['storage'] ?? ''}'.trim();
    if (storage.isNotEmpty && storage != 'false') return storage;
    return '${variant['name'] ?? ''}'.trim();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final ram = '${variant['ram'] ?? ''}'.trim();
    final memory = ram.isEmpty || ram == 'false' ? null : '$ram RAM';
    final price = inr((variant['max_price'] as num?) ?? 0);
    final label = labelOf(variant);

    final style = AppSell.variantName(text);
    final roomy =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) /
            style.fontSize! >
        AppSell.roomyScale;
    final name = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: style),
        if (memory != null) Text(memory, style: AppSell.variantSmall(text)),
      ],
    );
    final up = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: roomy
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text('Get up to', style: AppSell.variantSmall(text)),
        Text(price, style: AppSell.variantPrice(text)),
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSell.variantGap),
      child: SellChoice(
        chosen: selected,
        label: [label, ?memory, 'get up to $price'].join(', '),
        onTap: onTap,
        height: AppSell.variant,
        padding: AppSell.variantPad,
        child: Row(
          children: [
            SellRadio(chosen: selected),
            const SizedBox(width: AppSell.radioGap),
            Expanded(
              // Beside each other there is no room for large words.
              child: roomy
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [name, up],
                    )
                  : name,
            ),
            if (!roomy) ...[const SizedBox(width: AppSell.gap), up],
          ],
        ),
      ),
    );
  }
}
