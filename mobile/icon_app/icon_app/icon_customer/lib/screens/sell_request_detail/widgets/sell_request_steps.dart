import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/drawing.dart';
import '../../repair_landing/widgets/repair_card.dart';

/// Whether the phone is brought to a store, and not fetched.
bool isDropOff(Map<String, dynamic> request) =>
    request['service_mode'] == 'store';

/// Right after booking: that it worked, and what happens next.
class SellBookedCard extends StatelessWidget {
  final Map<String, dynamic> request;

  const SellBookedCard({super.key, required this.request});

  @override
  Widget build(BuildContext context) {
    final drop = isDropOff(request);
    final store = request['store'];
    final name = store is Map && store['name'] is String
        ? '${store['name']}'
        : 'the store';
    return MergeSemantics(
      child: Container(
        padding: AppSell.bookedPad,
        decoration: BoxDecoration(
          gradient: AppSell.bookedGround(context.colors),
          borderRadius: AppSell.cardR,
        ),
        child: Row(
          children: [
            const Drawing(AppSell.booked, height: AppSell.bookedPicture),
            const SizedBox(width: AppSell.bookedGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    drop ? 'Drop-off booked!' : 'Pickup booked!',
                    style: AppSell.bookedTitle(context.text),
                  ),
                  const SizedBox(height: AppSell.bookedTextTop),
                  Text(
                    drop
                        ? 'Bring your phone to $name.'
                        : 'Our agent will call before arriving.',
                    style: AppSell.bookedText(context.text),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How far the request is: a tick for what is done, and a pale ring for what is
/// still to come.
class SellSteps extends StatelessWidget {
  final Map<String, dynamic> request;

  const SellSteps({super.key, required this.request});

  static const _states = ['new', 'scheduled', 'inspected', 'purchased', 'paid'];
  static const _pickup = [
    'Pickup requested',
    'Pickup scheduled',
    'Device inspected',
    'Device collected',
    'Payment sent',
  ];
  static const _store = [
    'Request received',
    'Store visit confirmed',
    'Device inspected',
    'Device handed over',
    'Payment sent',
  ];

  @override
  Widget build(BuildContext context) {
    final steps = isDropOff(request) ? _store : _pickup;
    final now = _states.indexOf('${request['state']}');
    return RepairCard(
      radius: AppSell.cardR,
      padding: AppSell.stepsPad,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, words) in steps.indexed)
            Semantics(
              container: true,
              label:
                  '$words, '
                  '${i > now
                      ? 'still to come'
                      : i == now
                      ? 'reached'
                      : 'done'}',
              excludeSemantics: true,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Mark(
                      done: i <= now,
                      last: i == steps.length - 1,
                      passed: i < now,
                    ),
                    const SizedBox(width: AppSell.markGap),
                    Expanded(
                      child: _words(
                        context,
                        words,
                        i,
                        now,
                        last: i == steps.length - 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _words(
    BuildContext context,
    String words,
    int i,
    int now, {
    required bool last,
  }) {
    final style = i == now
        ? AppSell.stateNow(context.text)
        : AppSell.state(context.text, reached: i < now);
    final line = AppMarket.line(style, MediaQuery.textScalerOf(context));
    return Padding(
      // The first line stands beside the middle of the mark.
      padding: EdgeInsets.only(
        top: ((AppSell.mark - line) / 2).clamp(0, AppSell.mark),
        bottom: last ? 0 : AppSell.stateFoot,
      ),
      child: Text(words, style: style),
    );
  }
}

class _Mark extends StatelessWidget {
  final bool done;
  final bool passed;
  final bool last;

  const _Mark({required this.done, required this.passed, required this.last});

  @override
  Widget build(BuildContext context) {
    final rest = context.market.fieldEdge;
    final green = context.colors.success;
    return Column(
      children: [
        Container(
          width: AppSell.mark,
          height: AppSell.mark,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? green : null,
            border: done
                ? null
                : Border.all(color: rest, width: AppSell.markLine),
          ),
          child: done
              ? AppIcon(
                  AppGlyph.check,
                  size: AppSell.markIcon,
                  color: context.colors.surface,
                )
              : null,
        ),
        if (!last)
          Expanded(
            child: Container(
              width: AppSell.markLine,
              constraints: const BoxConstraints(minHeight: AppSell.markJoin),
              margin: const EdgeInsets.symmetric(vertical: AppSell.markJoinGap),
              color: passed ? green : rest,
            ),
          ),
      ],
    );
  }
}

/// In place of the steps, when there are none left: what the shop calls the
/// state it is in.
class SellCancelledCard extends StatelessWidget {
  final String label;

  const SellCancelledCard({super.key, required this.label});

  @override
  Widget build(BuildContext context) => RepairCard(
    radius: AppSell.cardR,
    padding: AppSell.stepsPad,
    child: Row(
      children: [
        Container(
          width: AppSell.mark,
          height: AppSell.mark,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.colors.danger,
          ),
          child: AppIcon(
            AppGlyph.close,
            size: AppSell.markIcon,
            color: context.colors.surface,
          ),
        ),
        const SizedBox(width: AppSell.markGap),
        Expanded(child: Text(label, style: AppSell.stateNow(context.text))),
      ],
    ),
  );
}
