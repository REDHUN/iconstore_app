import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/design.dart';
import '../../core/format.dart';
import '../../screens/sell_start/sell_start_screen.dart';
import '../../state/cart_state.dart';
import '../../theme/theme.dart';
import 'design/icon_primitives.dart';

/// Card allowing customers to attach or manage an old-phone trade-in credit.
class ExchangeOfferCard extends StatelessWidget {
  const ExchangeOfferCard({super.key});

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
    final d = IconDesign.of(context);
    return Selector<CartState, ExchangeSelection?>(
      selector: (_, c) => c.exchange,
      builder: (context, exchange, _) {
        if (exchange == null) {
          return IconCard(
            onTap: () => _pickExchange(context),
            padding: const EdgeInsets.all(IconSpace.md),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    // Lime: the exchange offer is the one thing on the page
                    // asking to be noticed rather than read in order.
                    color: d.accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.swap_horiz_rounded,
                    color: context.colors.mainOn(d.accent),
                  ),
                ),
                const SizedBox(width: IconSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Exchange your old phone',
                        style: context.iconType.product,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Get instant credit towards this order',
                        style: context.iconType.caption,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: d.textSecondary),
              ],
            ),
          );
        }

        return IconCard(
          padding: const EdgeInsets.all(IconSpace.md),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: d.accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.swap_horiz_rounded,
                  color: context.colors.mainOn(d.accent),
                ),
              ),
              const SizedBox(width: IconSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Exchange: ${exchange.deviceName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.iconType.product,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Up to ${inr(exchange.quotedPrice)} credit applied',
                      style: context.iconType.caption,
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => _pickExchange(context),
                child: const Text('Change'),
              ),
              IconActionButton(
                Icons.close_rounded,
                tooltip: 'Remove exchange',
                onTap: () => context.read<CartState>().clearExchange(),
              ),
            ],
          ),
        );
      },
    );
  }
}
