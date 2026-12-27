import 'package:flutter/material.dart';

import '../../../common/widgets/request_widgets.dart' show formatRequestAddress;
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../repair_landing/widgets/repair_card.dart';
import '../../repair_landing/widgets/repair_phone_photo.dart';
import 'sell_request_steps.dart';

/// The phone of a sell request with its price, and where, when and how it is
/// fetched or brought and paid. What the server has nothing for is left out.
class SellRequestDetailCard extends StatelessWidget {
  final Map<String, dynamic> request;

  const SellRequestDetailCard({super.key, required this.request});

  /// The server sends null or false for what has not been filled in.
  static String _of(Object? value) => value is String ? value.trim() : '';

  List<(String, String)> _facts() {
    final store = request['store'];
    final payout = [
      _of(request['payout_method']).toUpperCase(),
      _of(request['upi_id']),
    ].where((words) => words.isNotEmpty).join(' ');
    final date = _of(request['pickup_date']);
    return [
      if (isDropOff(request))
        (
          'Store',
          store is Map
              ? [
                  _of(store['name']),
                  _of(store['address']),
                ].where((words) => words.isNotEmpty).join('\n')
              : '',
        )
      else ...[
        (
          'Pickup',
          [
            if (date.isNotEmpty) niceDate(date),
            // "12:00 PM" stays together where there is no room for the line.
            _of(
              request['pickup_slot_label'],
            ).replaceAll(RegExp(r' (?=[AP]M\b)'), '\u00A0'),
          ].where((words) => words.isNotEmpty).join('\n'),
        ),
        ('Address', formatRequestAddress(request['address'] as Map?)),
      ],
      ('Payout', payout),
      ('Payment ref', _of(request['payout_reference'])),
    ].where((fact) => fact.$2.isNotEmpty).toList();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final last = request['final_price'];
    return RepairCard(
      radius: AppSell.cardR,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: AppSell.devicePad,
            child: Row(
              children: [
                Container(
                  width: AppSell.deviceTile.width,
                  height: AppSell.deviceTile.height,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: AppSell.photoGround(context.colors),
                    borderRadius: AppSell.deviceTileR,
                  ),
                  child: SizedBox(
                    height: AppSell.devicePhoto,
                    child: RepairPhonePhoto(request['image']?.toString()),
                  ),
                ),
                const SizedBox(width: AppSell.deviceGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${request['device'] ?? ''}',
                        style: AppSell.deviceName(text),
                      ),
                      const SizedBox(height: AppSell.deviceLineTop),
                      Wrap(
                        spacing: AppSell.devicePrices,
                        runSpacing: AppSell.deviceLineTop,
                        children: [
                          _Price(
                            'Quoted price',
                            request['quoted_price'] as num?,
                            AppSell.total(text),
                          ),
                          if (last is num && last > 0)
                            _Price(
                              'Final price',
                              last,
                              AppSell.finalPrice(text, context.colors.success),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSell.factSide,
              0,
              AppSell.factSide,
              AppSell.factFoot,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (name, value) in _facts()) ...[
                  Divider(height: AppSize.hairline, color: context.market.rule),
                  _Fact(name, value),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Price extends StatelessWidget {
  final String name;
  final num? price;
  final TextStyle style;

  const _Price(this.name, this.price, this.style);

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: AppSell.deviceWords(context.text)),
        Text(inr(price), maxLines: 1, style: style),
      ],
    ),
  );
}

/// "Pickup" and when it is: beside each other, or for large words the one over
/// the other.
class _Fact extends StatelessWidget {
  final String name;
  final String value;

  const _Fact(this.name, this.value);

  @override
  Widget build(BuildContext context) {
    final label = Text(name, style: AppSell.factWords(context.text));
    final words = Text(value, style: AppSell.factText(context.text));
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSell.fact),
        padding: const EdgeInsets.symmetric(vertical: AppSell.factPad),
        child: MediaQuery.textScalerOf(context).scale(1) > AppSell.roomyScale
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [label, words],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: AppSell.factName, child: label),
                  Expanded(child: words),
                ],
              ),
      ),
    );
  }
}
