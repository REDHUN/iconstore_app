import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/format.dart';
import '../../../state/cart_state.dart';
import '../../../theme/theme.dart';
import '../../repair_landing/widgets/repair_card.dart';

/// What the phones cost and what the old phone takes off. Only with an exchange:
/// without one it would repeat the total in the bar.
class CartTotals extends StatelessWidget {
  const CartTotals({super.key});

  @override
  Widget build(BuildContext context) =>
      Selector<
        CartState,
        ({bool shown, double items, double credit, double net})
      >(
        selector: (_, cart) => (
          shown: cart.exchange != null,
          items: cart.total,
          credit: cart.exchangeCredit,
          net: cart.netTotal,
        ),
        builder: (context, sum, _) {
          if (!sum.shown) return const SizedBox.shrink();
          final text = context.text;
          final label = AppCart.listLabel(text);
          final total = AppCart.listTotal(text);
          return Padding(
            padding: const EdgeInsets.only(top: AppCart.gap),
            child: RepairCard(
              radius: AppCart.cardR,
              padding: AppCart.listPad,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _row(
                    'Items total',
                    label,
                    inr(sum.items),
                    AppCart.listValue(text),
                  ),
                  const SizedBox(height: AppCart.listGap),
                  _row(
                    'Exchange',
                    label,
                    '−${inr(sum.credit)}',
                    AppCart.listCredit(text, context.colors.success),
                  ),
                  const SizedBox(height: AppCart.ruleGap),
                  SizedBox(
                    height: AppSize.hairline,
                    child: ColoredBox(color: context.market.rule),
                  ),
                  const SizedBox(height: AppCart.ruleGap),
                  _row('Order total', total, inr(sum.net), total),
                ],
              ),
            ),
          );
        },
      );

  /// The amount goes under its name where there is no room beside it.
  Widget _row(String name, TextStyle nameStyle, String sum, TextStyle style) =>
      MergeSemantics(
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.s12,
          children: [
            Text(name, style: nameStyle),
            Text(sum, style: style),
          ],
        ),
      );
}
