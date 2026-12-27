import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../core/format.dart';
import '../../state/cart_state.dart';
import '../../theme/theme.dart';
import '../../ui/components/components.dart';
import '../login/login_screen.dart';
import '../sell_booking/sell_booking_screen.dart';
import 'quote_breakdown.dart';
import 'widgets/sell_quote_summary_card.dart';

class SellQuoteScreen extends StatefulWidget {
  final Map<String, dynamic> model;
  final Map<String, dynamic> variant;
  final Map<String, dynamic> quote;
  final List<int> optionIds;

  /// What each answer meant, carried from the questionnaire so the breakdown
  /// can say why the price moved rather than echoing the answers back.
  final List<QuoteReason> reasons;

  final bool exchangeMode;

  const SellQuoteScreen({
    super.key,
    required this.model,
    required this.variant,
    required this.quote,
    required this.optionIds,
    this.reasons = const [],
    this.exchangeMode = false,
  });

  @override
  State<SellQuoteScreen> createState() => _SellQuoteScreenState();
}

class _SellQuoteScreenState extends State<SellQuoteScreen> {
  /// Open to begin with: the reasons are the point of the screen, and a
  /// seller surprised by the figure should not have to go looking for them.
  bool _showWorking = true;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final breakdown = QuoteBreakdown.of(
      widget.quote,
      baseLabel: 'Max price for ${widget.variant['name']}',
      reasons: widget.reasons,
    );
    final price = breakdown.total;

    // In exchange mode the credit is being spent on a phone already in the
    // bag, so the bag is where the "after exchange" figure comes from.
    final cart = context.watch<CartState>();
    final buying = widget.exchangeMode && cart.items.isNotEmpty
        ? cart.items.first
        : null;

    return Scaffold(
      backgroundColor: colors.pageGround,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(
            'Your price',
            eyebrow: 'Step 4 of 4',
            back: true,
            navy: true,
            bottom: StepProgress(labels: StepProgress.sell, currentIndex: 3),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                0,
                AppSpacing.page,
                AppSpacing.s32,
              ),
              children: [
                SellQuoteSummaryCard(
                  model: widget.model,
                  variant: widget.variant,
                  price: price,
                ),
                if (buying != null) ...[
                  const SizedBox(height: AppSpacing.s12),
                  ExchangeEffectRow(
                    productName: buying.name,
                    productImage: buying.image,
                    productPrice: buying.price,
                    credit: price,
                  ),
                ],
                const SizedBox(height: AppSpacing.s24),
                Row(
                  children: [
                    const Expanded(child: Eyebrow('How we got here')),
                    TextAction(
                      label: _showWorking ? 'Hide' : 'Show',
                      trailingIcon: _showWorking
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      onPressed: () =>
                          setState(() => _showWorking = !_showWorking),
                    ),
                  ],
                ),
                if (_showWorking) ...[
                  const SizedBox(height: AppSpacing.s12),
                  SellQuoteDeductionsCard(breakdown: breakdown),
                ],
                const SizedBox(height: AppSpacing.s12),
                const AppNotice(
                  'The final price is confirmed after a quick check at '
                  'pickup. Remove your iCloud or Google account before '
                  'pickup.',
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomAction(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrimaryButton(
              label: widget.exchangeMode
                  ? 'Apply ${inr(price)} exchange credit'
                  : 'Sell for ${inr(price)}',
              onPressed: () => _confirm(context, price),
            ),
            const SizedBox(height: AppSpacing.s4),
            // A way back into the answers that does not look like a mistake
            // has been made: the quote is only as good as what was said about
            // the phone, and sellers do get a question wrong.
            TextAction(
              label: 'Recheck my answers',
              onPressed: () => Navigator.maybePop(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirm(BuildContext context, num price) async {
    if (widget.exchangeMode) {
      Navigator.pop(
        context,
        ExchangeSelection(
          variantId: widget.variant['id'] as int,
          deviceName:
              '${widget.model['display_name']} (${widget.variant['name']})',
          optionIds: widget.optionIds,
          quotedPrice: price.toDouble(),
        ),
      );
      return;
    }
    if (!await ensureLoggedIn(context) || !context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SellBookingScreen(
          variant: widget.variant,
          quote: widget.quote,
          optionIds: widget.optionIds,
        ),
      ),
    );
  }
}
