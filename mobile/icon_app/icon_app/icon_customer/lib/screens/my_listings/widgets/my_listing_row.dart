import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/listing_picture.dart';
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_pressable.dart';

/// One of the seller's own ads: what it costs, what it is, how it stands, and
/// what can be done with it.
///
/// The whole card opens the ad. A screen reader hears it once, as one thing, and
/// then its buttons.
class MyListingRow extends StatefulWidget {
  final Map<String, dynamic> listing;
  final VoidCallback onTap;

  /// Each is done when the server has answered.
  final Future<void> Function() onRenew;
  final Future<void> Function() onMarkSold;
  final Future<void> Function() onRelist;

  const MyListingRow({
    super.key,
    required this.listing,
    required this.onTap,
    required this.onRenew,
    required this.onMarkSold,
    required this.onRelist,
  });

  @override
  State<MyListingRow> createState() => _MyListingRowState();
}

class _MyListingRowState extends State<MyListingRow> {
  /// The button that waits for the server.
  String? _waiting;

  Future<void> _ask(String label, Future<void> Function() ask) async {
    if (_waiting != null) return;
    AppHaptics.tap();
    setState(() => _waiting = label);
    try {
      await ask();
    } finally {
      if (mounted) setState(() => _waiting = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.listing;
    final text = context.text;
    final state = l['state'];
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final small = scale > AppSeller.roomyScale;
    final size = small ? AppSeller.photoSmall : AppSeller.photo;
    final price = inr(l['price'] as num?);
    final title = '${l['title'] ?? ''}';
    final how = [
      '${l['state_label'] ?? ''}'.trim(),
      // "22 h ago" stays together on a line.
      timeAgo(l['published_at'] as String?).replaceAll(' ', '\u00A0'),
    ].where((words) => words.isNotEmpty).join(' · ');
    final inspected = l['is_inspected'] == true;

    final buttons = [
      if (state == 'active' && l['needs_renewal'] == true)
        _button('Renew', widget.onRenew, orange: true),
      if (state == 'active') _button('Mark sold', widget.onMarkSold),
      if (state == 'sold') _button('Relist', widget.onRelist),
    ];

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: AppSeller.cardR,
          boxShadow: context.market.cardShadow,
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSeller.adPad,
          AppSeller.adPad,
          AppSeller.adPad,
          AppSeller.adPad - AppSeller.actionOut,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: AppSeller.actionOut),
              child: Opacity(
                opacity: state == 'sold' ? AppSeller.soldPhoto : 1,
                child: ClipRRect(
                  borderRadius: AppSeller.photoR,
                  child: SizedBox.fromSize(
                    size: size,
                    child: ListingPicture(
                      l['image'] as String?,
                      centred: true,
                      ground: AppSeller.photoGround(context.colors),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSeller.adWords),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    button: true,
                    excludeSemantics: true,
                    label: [
                      title,
                      if (inspected) 'iCON inspected',
                      price,
                      how,
                    ].where((words) => words.isNotEmpty).join(', '),
                    onTap: widget.onTap,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: AppSeller.priceTop),
                        Text(price, style: AppSeller.price(text)),
                        const SizedBox(height: AppSeller.titleTop),
                        // The badge goes under a title that needs the line.
                        Wrap(
                          spacing: AppSeller.badgeGap,
                          runSpacing: AppSeller.titleTop,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              title,
                              maxLines: AppSeller.titleLines(scale),
                              overflow: scale > 1
                                  ? null
                                  : TextOverflow.ellipsis,
                              style: AppSeller.title(text),
                            ),
                            if (inspected) const InspectedBadge(),
                          ],
                        ),
                        if (how.isNotEmpty) ...[
                          const SizedBox(height: AppSeller.stateTop),
                          _State(state: state, words: how),
                        ],
                      ],
                    ),
                  ),
                  if (buttons.isEmpty)
                    const SizedBox(height: AppSeller.actionOut)
                  else ...[
                    const SizedBox(
                      height: AppSeller.actionsTop - AppSeller.actionOut,
                    ),
                    Wrap(spacing: AppSeller.actionGap, children: buttons),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _button(
    String label,
    Future<void> Function() ask, {
    bool orange = false,
  }) {
    final colors = context.colors;
    final on = orange
        ? AppSeller.renewWords(colors)
        : AppMarket.ink(context.text);
    final busy = _waiting == label;
    return Semantics(
      container: true,
      child: AppPressable(
        // While it waits a tap does nothing. It must not open the ad either.
        onTap: _waiting == null ? () => _ask(label, ask) : () {},
        semanticLabel: busy ? '$label, please wait' : label,
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Opacity(
            opacity: _waiting == null || busy ? 1 : AppSeller.actionRest,
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSeller.action),
              padding: AppSeller.actionPad,
              decoration: BoxDecoration(
                color: orange
                    ? AppSeller.renew(colors)
                    : AppSeller.sold(colors),
                borderRadius: AppSeller.actionR,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Keeps the button as wide as it is.
                  Visibility.maintain(
                    visible: !busy,
                    child: Text(
                      label,
                      style: AppSeller.actionWords(context.text, on),
                    ),
                  ),
                  if (busy)
                    SizedBox.square(
                      dimension: AppSeller.actionWait,
                      child: CircularProgressIndicator(
                        strokeWidth: AppSeller.actionWaitLine,
                        color: on,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A dot and "Active · 22 h ago".
class _State extends StatelessWidget {
  final Object? state;
  final String words;

  const _State({required this.state, required this.words});

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            width: AppSeller.dot,
            height: AppSeller.dot,
            margin: const EdgeInsets.only(right: AppSeller.dotGap),
            decoration: BoxDecoration(
              color: AppSeller.state(context.colors, state),
              shape: BoxShape.circle,
            ),
          ),
        ),
        TextSpan(text: words),
      ],
    ),
    style: AppSeller.stateWords(context.text),
  );
}
