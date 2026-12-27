import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_primitives.dart';
import '../../../common/widgets/listing_picture.dart';
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import 'map_pins.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The phones of the map as one row of cards at its foot.
///
/// A card always comes to rest at the page's margin, with a piece of the next
/// one in sight, so there is always one card that is "the" card: the one whose
/// pin is chosen. The last one can reach that place too.
/// ─────────────────────────────────────────────────────────────────────────────
class MapCards extends StatelessWidget {
  final List<MapPhone> phones;
  final ScrollController controller;
  final ValueChanged<Map<String, dynamic>> onOpen;

  /// The row has come to rest at this card.
  final ValueChanged<int> onStop;

  const MapCards({
    super.key,
    required this.phones,
    required this.controller,
    required this.onOpen,
    required this.onStop,
  });

  /// From one card to the next, in a row [room] wide.
  static double stepOf(double room) =>
      math.min(
        AppMarket.mapCard.width,
        room - AppSpacing.page - AppMarket.mapCardGap - AppMarket.mapCardNext,
      ) +
      AppMarket.mapCardGap;

  static double heightOf(BuildContext context) => MapCard.heightOf(context);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final step = stepOf(box.maxWidth);
      return NotificationListener<ScrollEndNotification>(
        onNotification: (end) {
          onStop(
            (end.metrics.pixels / step).round().clamp(0, phones.length - 1),
          );
          return false;
        },
        child: ListView.builder(
          controller: controller,
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          physics: MapCardStop(step),
          padding: EdgeInsets.only(
            left: AppSpacing.page,
            right: math.max(0, box.maxWidth - AppSpacing.page - step),
          ),
          itemExtent: step,
          itemCount: phones.length,
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.only(right: AppMarket.mapCardGap),
            child: MapCard(
              key: ValueKey(phones[i].id),
              listing: phones[i].ad,
              onOpen: () => onOpen(phones[i].ad),
            ),
          ),
        ),
      );
    },
  );
}

/// Lets a row of cards come to rest only where a card begins, one card further
/// with each swipe.
class MapCardStop extends ScrollPhysics {
  final double step;

  const MapCardStop(this.step, {super.parent});

  @override
  MapCardStop applyTo(ScrollPhysics? ancestor) =>
      MapCardStop(step, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final at = position.pixels;
    // Past an end: the usual way back.
    if ((velocity <= 0 && at <= position.minScrollExtent) ||
        (velocity >= 0 && at >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    final push = velocity.abs() > tolerance.velocity ? 0.5 * velocity.sign : 0;
    final to = ((at / step + push).roundToDouble() * step).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((to - at).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      at,
      to,
      velocity,
      tolerance: tolerance,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// One phone of the map: its photo, what it costs, where it is, and the way
/// there.
///
/// A screen reader hears it once, as one thing, and then its heart and buttons.
class MapCard extends StatelessWidget {
  final Map<String, dynamic> listing;
  final VoidCallback onOpen;

  const MapCard({super.key, required this.listing, required this.onOpen});

  static double _buttonOf(BuildContext context) => math.max(
    AppMarket.mapCardButton,
    AppMarket.line(
          AppMarket.button(context.text, context.market.onFill),
          MediaQuery.textScalerOf(context),
        ) +
        AppMarket.mapCardButtonPad * 2,
  );

  /// The same for every phone, at the text size in [context].
  static double heightOf(BuildContext context) {
    final text = context.text;
    final scaler = MediaQuery.textScalerOf(context);
    double line(TextStyle style) =>
        AppMarket.line(style, scaler).ceilToDouble();
    return math.max(
      AppMarket.mapCard.height,
      AppMarket.mapCardPad.vertical +
          line(AppMarket.price(text)) +
          AppMarket.mapCardNameTop +
          line(AppMarket.name(text)) +
          AppMarket.mapCardWhereTop +
          line(AppMarket.mapWhere(text)) +
          AppMarket.mapCardButtonsTop +
          _buttonOf(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = listing;
    final sold = l['state'] == 'sold';
    const pad = AppMarket.mapCardPad;

    return ReadInOrder(
      children: [
        Positioned.fill(
          child: ReadInOrder.part(
            0,
            AppPressableCard(
              onTap: onOpen,
              semanticLabel: marketplaceWords(l),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: AppMarket.mapCardR,
                  boxShadow: context.market.cardShadow,
                ),
                child: ClipRRect(
                  borderRadius: AppMarket.mapCardR,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: AppMarket.mapCardPhoto,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ListingPicture(
                              l['image'] as String?,
                              centred: true,
                            ),
                            if (sold)
                              const Positioned(
                                left: AppMarket.pillAt,
                                top: AppMarket.pillAt,
                                child: IconBadge.primary('Sold'),
                              ),
                            if (l['is_inspected'] == true)
                              const Positioned(
                                left: AppMarket.pillAt,
                                right: AppMarket.pillAt,
                                bottom: AppMarket.pillAt,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.bottomLeft,
                                  child: InspectedBadge(),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(padding: pad, child: _words(context)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: ReadInOrder.part(1, SaveHeart(l['id'] as int, bare: true)),
        ),
        Positioned(
          left: AppMarket.mapCardPhoto + pad.left,
          right: pad.right,
          bottom: pad.bottom,
          height: _buttonOf(context),
          child: ReadInOrder.part(
            2,
            Semantics(explicitChildNodes: true, child: _buttons(context)),
          ),
        ),
      ],
    );
  }

  Widget _words(BuildContext context) {
    final l = listing;
    final text = context.text;
    final time = timeAgo(l['published_at'] as String?);
    final where = [
      '${l['condition_label'] ?? ''}'.trim(),
      '${l['city'] ?? ''}'.trim(),
    ].where((words) => words.isNotEmpty).join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          // As far as the heart.
          padding: EdgeInsets.only(
            right: AppSize.minTap - AppMarket.mapCardPad.right,
          ),
          child: SizedBox(
            height: AppMarket.line(
              AppMarket.price(text),
              MediaQuery.textScalerOf(context),
            ).ceilToDouble(),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(inr(l['price'] as num?), style: AppMarket.price(text)),
                  if (time.isNotEmpty) ...[
                    const SizedBox(width: AppMarket.mapCardTimeGap),
                    Text(time, style: AppMarket.foot(text)),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppMarket.mapCardNameTop),
        Text(
          '${l['title']}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppMarket.name(text),
        ),
        const SizedBox(height: AppMarket.mapCardWhereTop),
        Row(
          children: [
            if (AppMarket.conditionDot(l['condition']) != null) ...[
              ConditionDot(l['condition']),
              const SizedBox(width: AppMarket.pillDotGap),
            ],
            Expanded(
              child: Text(
                where,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppMarket.mapWhere(text),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buttons(BuildContext context) => Row(
    children: [
      // Directions, not chat. The button used to say "Chat" and open the
      // listing like the one beside it, so the card offered the same action
      // twice under two names and promised a messaging feature the app does not
      // have. Where the listing is, is the thing a buyer standing on a map
      // actually wants next.
      if (marketplaceDirectionsUri(listing) != null) ...[
        Expanded(
          flex: AppMarket.mapCardDirections,
          child: _CardButton(
            label: 'Directions',
            icon: Icons.directions_outlined,
            onTap: () => openMarketplaceDirections(context, listing),
          ),
        ),
        const SizedBox(width: AppMarket.mapCardButtonGap),
      ],
      // A listing with no place on it gets one full-width button rather than a
      // dead one beside a live one.
      Expanded(
        flex: AppMarket.mapCardViewShare,
        child: _CardButton(label: 'View', onTap: onOpen),
      ),
    ],
  );
}

class _CardButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  /// With one it is the dark button, and without one the pale one.
  final IconData? icon;

  const _CardButton({required this.label, required this.onTap, this.icon});

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onTap,
    semanticLabel: label,
    enforceMinTap: false,
    child: Container(
      height: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppMarket.mapCardButtonPad,
      ),
      decoration: BoxDecoration(
        color: icon == null ? context.market.mapCardView : context.market.fill,
        borderRadius: AppRadius.chipR,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: AppMarket.mapCardIcon,
                color: context.market.onFill,
              ),
              const SizedBox(width: AppMarket.mapCardIconGap),
            ],
            Text(
              label,
              style: icon == null
                  ? AppMarket.mapView(context.text)
                  : AppMarket.button(context.text, context.market.onFill),
            ),
          ],
        ),
      ),
    ),
  );
}
