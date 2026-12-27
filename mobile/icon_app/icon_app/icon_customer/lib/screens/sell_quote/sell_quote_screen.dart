import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../state/cart_state.dart';
import '../../theme/theme.dart';
import '../login/login_screen.dart';
import '../repair_landing/widgets/repair_step_page.dart';
import '../sell_booking/sell_booking_screen.dart';
import '../sell_start/widgets/sell_bar.dart';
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

    return RepairStepPage(
      title: 'Your price',
      step: 4,
      steps: AppSell.steps,
      label: 'Get paid',
      bar: SellBar(
        label: widget.exchangeMode
            ? 'Apply ${inr(price)} exchange credit'
            : 'Sell for ${inr(price)}',
        onPressed: () => _confirm(context, price),
        // A way back into the answers that does not look like a mistake has been
        // made: the quote is only as good as what was said about the phone, and
        // sellers do get a question wrong.
        under: 'Recheck my answers',
        onUnder: () => Navigator.maybePop(context),
      ),
      child: ListView(
        padding: RepairStepPage.sides(context).copyWith(
          top: AppSell.pageTop,
          bottom: AppSell.pageFoot + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          SellQuoteSummaryCard(
            model: widget.model,
            variant: widget.variant,
            price: price,
          ),
          if (buying != null) ...[
            const SizedBox(height: AppSell.effectTop),
            ExchangeEffectRow(
              productName: buying.name,
              productImage: buying.image,
              productPrice: buying.price,
              credit: price,
            ),
          ],
          const SizedBox(height: AppSpacing.s20),
          SellQuoteHeading(
            open: _showWorking,
            onToggle: () => setState(() => _showWorking = !_showWorking),
          ),
          if (_showWorking) ...[
            const SizedBox(height: AppSpacing.s4),
            SellQuoteDeductionsCard(breakdown: breakdown),
          ],
          const SizedBox(height: AppSell.notesTop),
          const SellQuoteNotes(),
        ],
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
