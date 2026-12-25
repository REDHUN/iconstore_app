import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/format.dart';
import '../../../state/cart_state.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../sell_start/sell_start_screen.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The trade-in offer, as one row on the product page.
///
/// Before a phone is attached it is an invitation with a chevron; after, it
/// names the device and the credit, with a way to change or drop it. Both
/// states are the same row at the same height, so attaching an exchange does
/// not shove the specifications down the page.
///
/// The navigation and the [CartState] contract are the ones the old card used:
/// this replaces how it looks, not what it does.
/// ─────────────────────────────────────────────────────────────────────────────
class ProductExchangeCard extends StatelessWidget {
  const ProductExchangeCard({super.key});

  Future<void> _pickExchange(BuildContext context) async {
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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    return Selector<CartState, ExchangeSelection?>(
      selector: (_, c) => c.exchange,
      builder: (context, exchange, _) {
        final attached = exchange != null;

        final glyph = Container(
          width: AppSize.iconCircle,
          height: AppSize.iconCircle,
          decoration: BoxDecoration(
            color: colors.surfaceInverse,
            borderRadius: AppRadius.smallR,
          ),
          child: Icon(
            Icons.swap_horiz_rounded,
            size: AppSize.iconLg,
            color: colors.textOnInverse,
          ),
        );

        final body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              attached
                  ? 'Exchange: ${exchange.deviceName}'
                  : 'Exchange your old phone',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.label,
            ),
            Text(
              attached
                  ? 'Up to ${inr(exchange.quotedPrice)} credit applied'
                  : 'Get instant credit towards this order',
              maxLines: 2,
              style: text.caption,
            ),
          ],
        );

        if (!attached) {
          return AppCard(
            onTap: () => _pickExchange(context),
            semanticLabel:
                'Exchange your old phone. Get instant credit towards this order',
            padding: const EdgeInsets.all(AppSpacing.s12),
            child: Row(
              children: [
                glyph,
                const SizedBox(width: AppSpacing.s12),
                Expanded(child: body),
                Icon(
                  Icons.chevron_right_rounded,
                  size: AppSize.iconLg,
                  color: colors.textTertiary,
                ),
              ],
            ),
          );
        }

        return AppCard(
          color: colors.surfaceSelected,
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: Row(
            children: [
              glyph,
              const SizedBox(width: AppSpacing.s12),
              Expanded(child: body),
              TextAction(
                label: 'Change',
                onPressed: () => _pickExchange(context),
              ),
              const SizedBox(width: AppSpacing.s4),
              IconCircleButton(
                icon: Icons.close_rounded,
                semanticLabel: 'Remove exchange',
                onPressed: () => context.read<CartState>().clearExchange(),
              ),
            ],
          ),
        );
      },
    );
  }
}
