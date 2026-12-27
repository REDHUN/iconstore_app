import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/listing_picture.dart';
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/drawing.dart';
import '../../../ui/components/fit_labels.dart';

/// "128 GB" stays together on a line.
String keepStorage(String title) => title.replaceAllMapped(
  RegExp(r'(\d) (?=[GTM]B\b)'),
  (match) => '${match[1]}\u00A0',
);

/// The phone that the chat is about, on the sky under the name.
class ChatAdCard extends StatelessWidget {
  final Map<String, dynamic> listing;

  /// Whether the buyer can make an offer here.
  final bool offers;

  /// Null while a message is being sent.
  final VoidCallback? onOffer;

  const ChatAdCard({
    super.key,
    required this.listing,
    required this.offers,
    this.onOffer,
  });

  static const _offer = 'Make an offer';

  static double _button(BuildContext context, TextScaler scaler) {
    final style = AppChat.offer(context.text, context.colors.accent);
    return labelWidth(context, _offer, style, scaler) +
        AppChat.adButtonPad.horizontal;
  }

  /// Whether the button needs a row of its own.
  static bool _isUnder(BuildContext context, double width, TextScaler scaler) =>
      width -
          AppChat.adPad * 2 -
          AppChat.adPhoto.width -
          AppChat.adGap -
          AppChat.adBadgeGap -
          AppChat.adEnd -
          _button(context, scaler) <
      AppChat.adWordsLeast;

  /// How high the card is at the most, in [width] and at [scaler].
  static double heightOf(
    BuildContext context,
    Map<String, dynamic> listing, {
    required double width,
    required TextScaler scaler,
    required bool offers,
  }) {
    final price = AppMarket.line(AppChat.price(context.text), scaler);
    final title = AppMarket.line(AppChat.title(context.text), scaler);
    final badge = offers && listing['is_inspected'] == true;
    return AppChat.adPad * 2 +
        math.max(
          AppChat.adPhoto.height,
          price * (badge ? 2 : 1) + title * AppChat.adTitleLines,
        ) +
        (offers && _isUnder(context, width, scaler)
            ? AppChat.adButtonGap +
                  math.max(
                    AppSize.minTap,
                    AppMarket.line(
                          AppChat.offer(context.text, context.colors.accent),
                          scaler,
                        ) +
                        AppChat.adButtonPad.vertical,
                  )
            : 0);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scaler = MediaQuery.textScalerOf(context);
      final under = offers && _isUnder(context, box.maxWidth, scaler);
      final sold = listing['state'] == 'sold';
      final inspected = listing['is_inspected'] == true;

      return Container(
        padding: const EdgeInsets.all(AppChat.adPad),
        decoration: softCard(context, AppChat.adR),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AdPhoto(
                  listing['image'] as String?,
                  size: AppChat.adPhoto,
                  radius: AppChat.adPhotoR,
                ),
                const SizedBox(width: AppChat.adGap),
                Expanded(child: _words(context, badge: offers && inspected)),
                if (offers && !under) ...[
                  const SizedBox(width: AppChat.adBadgeGap),
                  _offerButton(context),
                  const SizedBox(width: AppChat.adEnd),
                ] else if (sold || (inspected && !offers)) ...[
                  const SizedBox(width: AppChat.adBadgeGap),
                  if (sold) const DarkBadge('Sold') else const InspectedBadge(),
                  const SizedBox(width: AppChat.adEnd),
                ],
              ],
            ),
            if (under) ...[
              const SizedBox(height: AppChat.adButtonGap),
              _offerButton(context),
            ],
          ],
        ),
      );
    },
  );

  Widget _words(BuildContext context, {required bool badge}) {
    final text = context.text;
    final price = listing['price'];
    final title = '${listing['title'] ?? ''}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (price is num || badge)
          Wrap(
            spacing: AppChat.adBadgeGap,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (price is num)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    inr(price),
                    maxLines: 1,
                    style: AppChat.price(text),
                  ),
                ),
              if (badge)
                const FittedBox(fit: BoxFit.scaleDown, child: InspectedBadge()),
            ],
          ),
        LayoutBuilder(
          builder: (context, box) {
            final style = AppChat.title(text);
            final shown = fitWhole(
              context,
              keepStorage(title),
              style,
              width: box.maxWidth,
              lines: AppChat.adTitleLines,
              least: AppChat.titleLeast,
            );
            return Semantics(
              label: title,
              excludeSemantics: true,
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: shown.scaler),
                child: Builder(
                  builder: (context) => SizedBox(
                    // Two lines of about the same length.
                    width: evenWidth(
                      context,
                      shown.words,
                      style,
                      width: box.maxWidth,
                    ).ceilToDouble().clamp(0, box.maxWidth),
                    child: Text(
                      shown.words,
                      maxLines: AppChat.adTitleLines,
                      style: style,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _offerButton(BuildContext context) {
    final colors = context.colors;
    return AppPressable(
      onTap: onOffer,
      semanticLabel: _offer,
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Opacity(
          opacity: onOffer == null ? AppChat.wait : 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppChat.adButton),
            padding: AppChat.adButtonPad,
            decoration: BoxDecoration(
              color: AppSeller.renew(colors),
              borderRadius: AppChat.adButtonR,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                _offer,
                maxLines: 1,
                style: AppChat.offer(
                  context.text,
                  AppSeller.renewWords(colors),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The photo of the ad on its pale tile.
class AdPhoto extends StatelessWidget {
  final String? url;
  final Size size;
  final BorderRadius radius;

  const AdPhoto(
    this.url, {
    super.key,
    required this.size,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: radius,
    child: SizedBox.fromSize(
      size: size,
      child: ListingPicture(
        url,
        centred: true,
        ground: AppSeller.photoGround(context.colors),
      ),
    ),
  );
}
