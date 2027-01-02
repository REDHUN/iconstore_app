import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../market/widgets/market_filter_bar.dart' show MarketSheetHandle;
import 'chat_ad_card.dart';

/// Asks how much the buyer offers for the phone. Null when they close the sheet.
Future<int?> askForOffer(BuildContext context, Map<String, dynamic> listing) =>
    showModalBottomSheet<int>(
      context: context,
      backgroundColor: context.colors.surface,
      isScrollControlled: true,
      showDragHandle: false,
      useSafeArea: true,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(borderRadius: AppMarket.sheetR),
      builder: (_) => _Offer(listing),
    );

class _Offer extends StatefulWidget {
  final Map<String, dynamic> listing;

  const _Offer(this.listing);

  @override
  State<_Offer> createState() => _OfferState();
}

class _OfferState extends State<_Offer> {
  late final _price = widget.listing['price'] as num;
  late final _typed = TextEditingController(
    text: amountText((_price * 0.9).round()),
  );

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _send() {
    final value = amountOf(_typed.text);
    if (value > 0) Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) => Padding(
    // Over the keyboard.
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const MarketSheetHandle(),
          Flexible(
            child: SingleChildScrollView(
              // On a low screen the field and the button are what is seen.
              reverse: true,
              padding: AppChat.offerPad,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SheetHead('Make an offer'),
                  const SizedBox(height: AppChat.offerAdTop),
                  _ad(context),
                  const SizedBox(height: AppChat.offerLabelTop),
                  // The field says it.
                  ExcludeSemantics(
                    child: Text(
                      'Your offer amount',
                      style: AppChat.offerLabel(context.text),
                    ),
                  ),
                  const SizedBox(height: AppChat.offerFieldTop),
                  _field(context),
                  const SizedBox(height: AppChat.offerButtonTop),
                  ValueListenableBuilder(
                    valueListenable: _typed,
                    builder: (context, typed, _) => PrimaryButton(
                      label: 'Send offer',
                      height: AppChat.offerButton,
                      radius: AppChat.offerButtonR,
                      color: context.market.fill,
                      restColor: AppRepair.rest(context.colors),
                      onPressed: amountOf(typed.text) > 0 ? _send : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _ad(BuildContext context) => MergeSemantics(
    child: Row(
      children: [
        AdPhoto(
          widget.listing['image'] as String?,
          size: AppChat.offerPhoto,
          radius: AppChat.offerPhotoR,
        ),
        const SizedBox(width: AppChat.adGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(inr(_price), style: AppChat.offerPrice(context.text)),
              Text(
                keepStorage('${widget.listing['title'] ?? ''}'),
                style: AppChat.offerTitle(context.text),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _field(BuildContext context) => AmountField(
    controller: _typed,
    label: 'Your offer amount',
    digits: AppChat.offerDigits,
    height: AppChat.offerField,
    radius: AppChat.offerFieldR,
    style: AppChat.amount(context.text),
    autofocus: true,
    onSubmitted: (_) => _send(),
  );
}
