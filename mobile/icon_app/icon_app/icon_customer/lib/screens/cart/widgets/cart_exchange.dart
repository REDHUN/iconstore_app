import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/common.dart';
import '../../../core/format.dart';
import '../../../state/cart_state.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../product_details/widgets/product_exchange_card.dart';

/// The old phone that goes with this order: the offer of the product page, and
/// once there is one, which phone it is and what it is worth.
class CartExchange extends StatelessWidget {
  const CartExchange({super.key});

  @override
  Widget build(BuildContext context) {
    final exchange = context.select<CartState, ExchangeSelection?>(
      (cart) => cart.exchange,
    );
    return exchange == null
        ? const ProductExchangeCard(
            height: AppCart.exchange,
            radius: AppCart.cardR,
          )
        : _Chosen(exchange);
  }
}

class _Chosen extends StatelessWidget {
  final ExchangeSelection exchange;

  const _Chosen(this.exchange);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final accent = AppRepair.change(colors);
    final words = AppCart.exchangeWords(text);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppProduct.exchangeGround(colors),
        borderRadius: AppCart.cardR,
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: AppCart.exchangePad),
            child: Row(
              children: [
                Container(
                  width: AppCart.exchangeTile,
                  height: AppCart.exchangeTile,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: AppCart.exchangeTileR,
                  ),
                  child: AppIcon(
                    AppGlyph.swap,
                    size: AppCart.exchangeIcon,
                    color: accent,
                  ),
                ),
                const SizedBox(width: AppCart.exchangeGap),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(
                          top: AppCart.exchangePad,
                          // Clear of the cross.
                          right:
                              AppCart.exchangeClose + AppCart.exchangeCloseAt,
                        ),
                        child: MergeSemantics(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Exchange', style: words),
                              Text(
                                exchange.deviceName,
                                style: AppCart.exchangeName(text),
                              ),
                              const SizedBox(height: AppCart.exchangeLineTop),
                              Text(
                                'Up to ${inr(exchange.quotedPrice)} credit applied',
                                style: words,
                              ),
                            ],
                          ),
                        ),
                      ),
                      AppPressable(
                        onTap: () => pickExchange(context),
                        semanticLabel: 'Change exchange',
                        enforceMinTap: false,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: AppSize.minTap,
                            minHeight: AppCart.exchangeChange,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.only(
                              top: AppCart.exchangeChangeTop,
                              bottom: AppCart.exchangePad,
                            ),
                            child: Text(
                              'Change',
                              style: AppCart.exchangeChangeWords(text, accent),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: AppCart.exchangeCloseAt,
            right: AppCart.exchangeCloseAt,
            child: AppPressable(
              onTap: () {
                AppHaptics.tap();
                context.read<CartState>().clearExchange();
              },
              semanticLabel: 'Remove exchange',
              enforceMinTap: false,
              child: SizedBox.square(
                dimension: AppCart.exchangeClose,
                child: Center(
                  child: AppIcon(
                    AppGlyph.close,
                    size: AppCart.exchangeIcon,
                    color: context.market.quiet,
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
