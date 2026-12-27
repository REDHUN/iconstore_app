import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';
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

/// "25,200", as [inr] writes it, without the ₹ that stands before the field.
String _amount(int value) => inr(value).replaceAll(RegExp(r'[^0-9,]'), '');

int _valueOf(String typed) =>
    int.tryParse(typed.replaceAll(RegExp(r'\D'), '')) ?? 0;

/// Numbers only, with the commas put in while they are typed.
class _AmountFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue old,
    TextEditingValue now,
  ) {
    final digits = now.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return TextEditingValue.empty;
    if (digits.length > AppChat.offerDigits) return old;
    final text = _amount(int.parse(digits));

    // The cursor stays behind as many digits, counted from the end.
    final end = now.selection.isValid ? now.selection.end : now.text.length;
    var after = now.text.substring(end).replaceAll(RegExp(r'\D'), '').length;
    var at = text.length;
    while (at > 0 && after > 0) {
      at--;
      if (text[at] != ',') after--;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: at),
    );
  }
}

class _Offer extends StatefulWidget {
  final Map<String, dynamic> listing;

  const _Offer(this.listing);

  @override
  State<_Offer> createState() => _OfferState();
}

class _OfferState extends State<_Offer> {
  late final _price = widget.listing['price'] as num;
  late final _typed = TextEditingController(
    text: _amount((_price * 0.9).round()),
  );

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _send() {
    final value = _valueOf(_typed.text);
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
                      onPressed: _valueOf(typed.text) > 0 ? _send : null,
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

  Widget _field(BuildContext context) {
    final style = AppChat.amount(context.text);
    return Container(
      constraints: const BoxConstraints(minHeight: AppChat.offerField),
      padding: AppChat.offerFieldPad,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppChat.offerFieldR,
        border: Border.all(
          color: context.market.fieldEdge,
          width: AppChat.offerLine,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, box) => ValueListenableBuilder(
          valueListenable: _typed,
          builder: (context, typed, _) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              // A long amount gets smaller, so that all of it is seen.
              textScaler: fitLabels(
                context,
                labels: ['₹${typed.text}'],
                style: style,
                room: box.maxWidth - AppChat.offerSignGap - AppChat.cursor,
              ),
            ),
            child: Row(
              children: [
                ExcludeSemantics(child: Text('₹', style: style)),
                const SizedBox(width: AppChat.offerSignGap),
                Expanded(
                  child: Semantics(
                    label: 'Your offer amount',
                    child: TextField(
                      controller: _typed,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      inputFormatters: [_AmountFormatter()],
                      onSubmitted: (_) => _send(),
                      style: style,
                      cursorColor: context.market.mark,
                      decoration: const InputDecoration(
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          vertical: AppSpacing.s12,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
