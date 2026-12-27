import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/format.dart';
import '../../../state/cart_state.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../sell_start/sell_start_screen.dart';

/// Asks which phone comes in exchange, and puts it with the cart.
Future<void> pickExchange(BuildContext context) async {
  final selection = await Navigator.push<ExchangeSelection>(
    context,
    MaterialPageRoute(
      builder: (_) => const SellStartScreen(exchangeMode: true),
    ),
  );
  if (selection != null && context.mounted) {
    context.read<CartState>().setExchange(selection);
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// The trade-in offer, as a peach card on the product page.
///
/// Before a phone is attached it is an invitation, and the whole card opens it;
/// after, it names the device and the credit, with a way to change or drop it.
/// Both states are the same card at the same height, so attaching an exchange
/// does not shove the highlights down the page.
///
/// The navigation and the [CartState] contract are the ones the old card used:
/// this replaces how it looks, not what it does.
/// ─────────────────────────────────────────────────────────────────────────────
class ProductExchangeCard extends StatelessWidget {
  /// How high it is at the least, and its corners: the cart has cards of its own.
  final double height;
  final BorderRadius radius;

  const ProductExchangeCard({
    super.key,
    this.height = AppProduct.exchange,
    this.radius = AppRadius.panelR,
  });

  static const _phone = 'assets/illustrations/props/exchange_phone.webp';

  @override
  Widget build(BuildContext context) {
    return Selector<CartState, ExchangeSelection?>(
      selector: (_, c) => c.exchange,
      builder: (context, exchange, _) {
        const title = 'Exchange your old phone';
        const line = 'Get instant credit towards this order';
        if (exchange == null) {
          return AppPressableCard(
            onTap: () => pickExchange(context),
            semanticLabel: '$title. $line',
            child: _Card(
              height: height,
              radius: radius,
              title: title,
              line: line,
              foot: const _Arrow(),
              footGap: AppSpacing.s12,
            ),
          );
        }
        return _Card(
          height: height,
          radius: radius,
          title: 'Exchange: ${exchange.deviceName}',
          line: 'Up to ${inr(exchange.quotedPrice)} credit applied',
          foot: Wrap(
            spacing: AppSpacing.s20,
            children: [
              TextAction(
                label: 'Change',
                onPressed: () => pickExchange(context),
              ),
              TextAction(
                label: 'Remove',
                onPressed: () => context.read<CartState>().clearExchange(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  final double height;
  final BorderRadius radius;
  final String title;
  final String line;
  final Widget foot;
  final double footGap;

  const _Card({
    required this.height,
    required this.radius,
    required this.title,
    required this.line,
    required this.foot,
    this.footGap = 0,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: radius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppProduct.exchangeGround(context.colors),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final phone = box.maxWidth * AppProduct.exchangePhone;
            final tall = phone / AppProduct.exchangePhoneAspect;
            return Stack(
              children: [
                Positioned(
                  right: AppSpacing.s8,
                  bottom: -tall * AppProduct.exchangePhoneSunk,
                  width: phone,
                  height: tall,
                  child: Image.asset(
                    ProductExchangeCard._phone,
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: height,
                    minWidth: double.infinity,
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.s20,
                      AppSpacing.s20,
                      phone + AppSpacing.s12,
                      AppSpacing.s16,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: context.text.cardTitle),
                        const SizedBox(height: AppSpacing.s4),
                        Text(line, style: context.text.bodySmall),
                        SizedBox(height: footGap),
                        foot,
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The dark circle that says the card opens. The card is the button.
class _Arrow extends StatelessWidget {
  const _Arrow();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: AppProduct.exchangeArrow,
      height: AppProduct.exchangeArrow,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.actionPrimary,
        shape: BoxShape.circle,
      ),
      child: AppIcon(
        AppGlyph.arrowRight,
        size: AppSize.iconTab,
        color: colors.onActionPrimary,
      ),
    );
  }
}
