import 'package:flutter/material.dart';

import '../../common/widgets/common.dart';
import '../../core/colors/app_colors.dart';
import '../../core/format.dart';
import '../../state/cart_state.dart';
import '../login/login_screen.dart';
import '../sell_booking/sell_booking_screen.dart';
import 'widgets/sell_quote_summary_card.dart';

class SellQuoteScreen extends StatelessWidget {
  final Map<String, dynamic> model;
  final Map<String, dynamic> variant;
  final Map<String, dynamic> quote;
  final List<int> optionIds;
  final bool exchangeMode;

  const SellQuoteScreen({
    super.key,
    required this.model,
    required this.variant,
    required this.quote,
    required this.optionIds,
    this.exchangeMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(
            'Your price',
            eyebrow: 'Step 4 of 4',
            back: true,
            bottom: StepProgress(step: 4),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                SellQuoteSummaryCard(
                  model: model,
                  variant: variant,
                  quote: quote,
                ),
                const SizedBox(height: 16),
                const GroupLabel('How we got here'),
                SellQuoteDeductionsCard(quote: quote),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDeep,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    'The final price is confirmed after a quick check at pickup. Remove your iCloud / Google account before handing over the phone.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomAction(
        child: FilledButton(
          onPressed: () async {
            final offered = ((quote['price'] as num?) ?? 0).toDouble();
            if (exchangeMode) {
              Navigator.pop(
                context,
                ExchangeSelection(
                  variantId: variant['id'] as int,
                  deviceName: '${model['display_name']} (${variant['name']})',
                  optionIds: optionIds,
                  quotedPrice: offered,
                ),
              );
              return;
            }
            if (!await ensureLoggedIn(context) || !context.mounted) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SellBookingScreen(
                  variant: variant,
                  quote: quote,
                  optionIds: optionIds,
                ),
              ),
            );
          },
          child: Text(
            exchangeMode
                ? 'Apply ${inr((quote['price'] as num?) ?? 0)} exchange credit'
                : 'Sell for ${inr((quote['price'] as num?) ?? 0)}',
          ),
        ),
      ),
    );
  }
}
