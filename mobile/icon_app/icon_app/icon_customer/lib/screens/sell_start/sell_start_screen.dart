import 'package:flutter/material.dart';

import '../../common/widgets/device_picker.dart';
import '../sell_variant/sell_variant_screen.dart';

void openSellModel(BuildContext context, Map<String, dynamic> model) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => SellVariantScreen(modelId: model['id'] as int),
    ),
  );
}

class SellStartScreen extends StatelessWidget {
  const SellStartScreen({super.key});

  @override
  Widget build(BuildContext context) => DevicePickerScreen(
    service: 'sell',
    title: 'Sell your phone',
    onModel: openSellModel,
  );
}
