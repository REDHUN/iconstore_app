import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../shell/widgets/light_empty.dart';

/// The sheet of a cart with nothing in it.
class CartEmpty extends StatelessWidget {
  final VoidCallback onBrowse;

  const CartEmpty({super.key, required this.onBrowse});

  @override
  Widget build(BuildContext context) => LightEmpty(
    picture: AppCart.bag,
    title: 'Your cart is empty',
    line: 'Browse certified refurbished phones and add one to your cart.',
    action: 'Browse phones',
    onAction: onBrowse,
  );
}
