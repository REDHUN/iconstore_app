import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/booking_fields.dart' show StorePickerViewModel;
import '../../../common/widgets/common.dart' show AppHaptics;
import '../../../common/widgets/shimmer.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../repair_landing/widgets/repair_card.dart';
import '../../sell_start/widgets/sell_radio.dart';

/// Whether the phone is fetched or brought: two cards side by side, or under each
/// other for large words.
class SellModes extends StatelessWidget {
  final String mode;
  final ValueChanged<String> onMode;

  const SellModes({super.key, required this.mode, required this.onMode});

  static const _modes = [
    ('pickup', 'Doorstep pickup', AppGlyph.truck),
    ('store', 'Drop at store', AppGlyph.store),
  ];

  @override
  Widget build(BuildContext context) {
    final roomy =
        MediaQuery.textScalerOf(context).scale(1) > AppSell.roomyScale;
    final cards = [
      for (final (value, words, glyph) in _modes)
        SellChoice(
          chosen: value == mode,
          label: words,
          onTap: () {
            AppHaptics.tap();
            onMode(value);
          },
          height: AppSell.mode,
          padding: AppSell.modePad,
          // Beside one whose words take two lines.
          alignment: Alignment.topLeft,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: AppSell.modeTile,
                    height: AppSell.modeTile,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppSell.modeGround(context.colors),
                      borderRadius: AppSell.modeTileR,
                    ),
                    child: AppIcon(
                      glyph,
                      size: AppSell.modeIcon,
                      color: AppSeller.mark(context.colors),
                    ),
                  ),
                  if (value == mode)
                    Container(
                      width: AppSell.modeTick,
                      height: AppSell.modeTick,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.market.fill,
                        shape: BoxShape.circle,
                      ),
                      child: AppIcon(
                        AppGlyph.check,
                        size: AppSell.modeTickIcon,
                        color: context.market.onFill,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSell.modeWordsTop),
              Text(words, style: AppSell.modeWords(context.text)),
            ],
          ),
        ),
    ];
    return roomy
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSell.gap,
            children: cards,
          )
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSell.gap,
              children: [for (final card in cards) Expanded(child: card)],
            ),
          );
  }
}

/// The stores a phone can be brought to. None is chosen beforehand.
class SellStores extends StatelessWidget {
  final int? selected;
  final ValueChanged<int> onChanged;

  const SellStores({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => StorePickerViewModel(service: 'sell')..load(),
    child: Consumer<StorePickerViewModel>(
      builder: (context, vm, _) {
        if (vm.loading) return const ShimmerStoreOptions();
        if (vm.error != null) {
          return RepairLoadError(message: '${vm.error}', onRetry: vm.load);
        }
        if (vm.stores.isEmpty) {
          return RepairCard(
            radius: AppSell.cardR,
            padding: AppSell.storePad,
            child: Text(
              'No stores available',
              style: AppSell.storeText(context.text),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSell.storeGap,
          children: [
            for (final store in vm.stores)
              _Store(
                store: Map<String, dynamic>.from(store as Map),
                chosen: selected == store['id'],
                onTap: () {
                  AppHaptics.tap();
                  onChanged(store['id'] as int);
                },
              ),
          ],
        );
      },
    ),
  );
}

class _Store extends StatelessWidget {
  final Map<String, dynamic> store;
  final bool chosen;
  final VoidCallback onTap;

  const _Store({
    required this.store,
    required this.chosen,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final lines = [
      // The server sends false for what has not been filled in.
      for (final key in ['address', 'opening_hours'])
        if (store[key] case final String words when words.trim().isNotEmpty)
          words.trim(),
    ];
    return SellChoice(
      chosen: chosen,
      label: ['${store['name']}', ...lines].join(', '),
      onTap: onTap,
      height: AppSell.storeLeast,
      padding: AppSell.storePad,
      child: Row(
        children: [
          SellRadio(chosen: chosen),
          const SizedBox(width: AppSell.radioGap),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${store['name']}',
                  style: AppSell.storeName(context.text),
                ),
                for (final words in lines) ...[
                  const SizedBox(height: AppSell.storeLineTop),
                  Text(words, style: AppSell.storeText(context.text)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
