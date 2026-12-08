import 'package:flutter/material.dart';

import '../../common/widgets/device_picker.dart';
import '../../state/cart_state.dart';
import '../sell_variant/sell_variant_screen.dart';

Future<void> openSellModel(
  BuildContext context,
  Map<String, dynamic> model, {
  bool exchangeMode = false,
}) async {
  final res = await Navigator.push<ExchangeSelection>(
    context,
    MaterialPageRoute(
      builder: (_) => SellVariantScreen(
        modelId: model['id'] as int,
        exchangeMode: exchangeMode,
      ),
    ),
  );
  if (exchangeMode && res != null && context.mounted) {
    Navigator.pop(context, res);
  }
}

class SellStartScreen extends StatelessWidget {
  final bool exchangeMode;

  const SellStartScreen({super.key, this.exchangeMode = false});

  @override
  Widget build(BuildContext context) => DevicePickerScreen(
    service: 'sell',
    title: exchangeMode ? 'Exchange your phone' : 'Sell your phone',
    onModel: (ctx, model) =>
        openSellModel(ctx, model, exchangeMode: exchangeMode),
  );
}
