import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/design.dart';
import '../../core/format.dart';
import '../../screens/login/login_screen.dart';
import '../../state/market_state.dart';
import '../../theme/theme.dart';
import '../../ui/components/app_feedback.dart';
import '../../ui/components/app_glyph.dart';
import '../../ui/components/app_surface.dart';
import '../../ui/components/fit_labels.dart';
import 'common.dart';
import 'design/icon_primitives.dart';
import 'listing_picture.dart';
import 'shimmer.dart';

const kMarketplaceConditions = {
  'like_new': ('Like new', 'No visible marks. Works perfectly.'),
  'good': ('Good', 'Light signs of use. Everything works.'),
  'fair': ('Fair', 'Visible scratches or dents. Everything works.'),
  'needs_repair': ('Needs repair', 'Something is broken or not working.'),
};

/// Formatted distance string for a marketplace card, or null if not centred.
String? marketplaceDistanceText(Object? km) {
  if (km is! num) return null;
  // A seller in your own town came out as "0 m", which reads as a broken
  // field rather than as "very close". Under 100m the number is noise and
  // the geocoding is not that precise anyway, so say the useful thing.
  if (km < 0.1) return ' · Nearby';
  return km < 1
      ? ' · ${(km * 1000).round()} m'
      : ' · ${km.toStringAsFixed(km < 10 ? 1 : 0)} km';
}

String? distanceText(Object? km) => marketplaceDistanceText(km);

/// A directions link to where a listing is, or null if the listing does not
/// say where that is.
///
/// Coordinates when the listing carries them, the town name when it does not:
/// a marketplace listing is pinned to a neighbourhood rather than to a door,
/// and sending someone to the middle of the right town beats sending them
/// nowhere. `dir/?api=1` is the documented cross-platform form — it opens the
/// Google Maps app where it is installed, the browser where it is not, and
/// lets the maps app pick the starting point, so the app never has to ask for
/// the buyer's location to offer this.
Uri? marketplaceDirectionsUri(Map<String, dynamic> listing) {
  final lat = listing['lat'];
  final lng = listing['lng'];
  final destination = (lat is num && lng is num)
      ? '$lat,$lng'
      : '${listing['city'] ?? ''}'.trim();
  if (destination.isEmpty) return null;
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': destination,
  });
}

/// Opens the maps app with directions to [listing], or says why it cannot.
Future<void> openMarketplaceDirections(
  BuildContext context,
  Map<String, dynamic> listing,
) async {
  final uri = marketplaceDirectionsUri(listing);
  final messenger = ScaffoldMessenger.maybeOf(context);
  var opened = false;
  if (uri != null) {
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      opened = false;
    }
  }
  if (!opened && messenger != null) {
    showAppMessage(
      messenger,
      kind: MessageKind.problem,
      text: 'Could not open directions',
    );
  }
}

/// Cover photo that fills its container, with the phone silhouette as fallback.
class ListingPhoto extends StatelessWidget {
  final String? url;
  final BorderRadius radius;

  const ListingPhoto(
    this.url, {
    super.key,
    this.radius = const BorderRadius.all(Radius.circular(IconRadius.md)),
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: context.colors.surfaceMuted,
      alignment: Alignment.center,
      child: LayoutBuilder(
        builder: (_, c) =>
            PhoneMock(height: (c.maxHeight * 0.6).clamp(24.0, 160.0)),
      ),
    );
    return ClipRRect(
      borderRadius: radius,
      child: url == null
          ? fallback
          : Image(
              image: CachedNetworkImageProvider(url!),
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, _, _) => fallback,
              loadingBuilder: (c, child, p) => p == null
                  ? child
                  : const ShimmerBox(
                      width: double.infinity,
                      height: double.infinity,
                      radius: BorderRadius.zero,
                    ),
            ),
    );
  }
}

/// Green "iCON inspected" badge applied to staff-verified marketplace listings.
class InspectedBadge extends StatelessWidget {
  final bool compact;

  const InspectedBadge({super.key, this.compact = true});

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: compact ? 7 : 10,
      vertical: compact ? 4 : 6,
    ),
    decoration: BoxDecoration(
      color: context.colors.actionPrimary,
      borderRadius: BorderRadius.circular(IconRadius.sm),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.verified_rounded,
          size: compact ? 11 : 14,
          color: context.colors.markOn(context.colors.actionPrimary),
        ),
        SizedBox(width: compact ? 4 : 6),
        Text(
          'iCON inspected',
          style: IconType.badge.copyWith(
            color: context.colors.onActionPrimary,
            fontSize: compact ? 9.5 : 12,
            letterSpacing: -0.1,
          ),
        ),
      ],
    ),
  );
}

/// The colour of a condition. Always beside its word, never instead of it.
class ConditionDot extends StatelessWidget {
  final Object? condition;

  const ConditionDot(this.condition, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = AppMarket.conditionDot(condition);
    if (color == null) return const SizedBox.shrink();
    return Container(
      width: AppMarket.dot,
      height: AppMarket.dot,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _ConditionPill extends StatelessWidget {
  final Object? condition;
  final String label;

  const _ConditionPill({required this.condition, required this.label});

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Container(
      constraints: const BoxConstraints(minHeight: AppMarket.pill),
      padding: const EdgeInsets.symmetric(horizontal: AppMarket.pillPad),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.chipR,
        boxShadow: context.market.chipShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (AppMarket.conditionDot(condition) != null) ...[
            ConditionDot(condition),
            const SizedBox(width: AppMarket.pillDotGap),
          ],
          Text(label, style: AppMarket.condition(context.text)),
        ],
      ),
    ),
  );
}

/// Heart toggle wired directly to [MarketState] saved state.
///
/// Drawn 34 round in the middle of a full tap area.
class SaveHeart extends StatelessWidget {
  final int listingId;

  /// Without the white circle, on a card's own white.
  final bool bare;

  /// How large the bare heart is drawn.
  final double size;

  const SaveHeart(
    this.listingId, {
    super.key,
    this.bare = false,
    this.size = AppMarket.heartBare,
  });

  @override
  Widget build(BuildContext context) {
    final saved = context.select<MarketState, bool>(
      (m) => m.isSaved(listingId),
    );
    return Semantics(
      button: true,
      toggled: saved,
      label: 'Save phone',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          AppHaptics.tap();
          if (!await ensureLoggedIn(context) || !context.mounted) return;
          context.read<MarketState>().toggleSaved(listingId);
        },
        child: SizedBox.square(
          dimension: AppSize.minTap,
          child: Center(
            child: Container(
              width: AppMarket.heart,
              height: AppMarket.heart,
              alignment: Alignment.center,
              decoration: bare
                  ? null
                  : BoxDecoration(
                      color: context.colors.surface,
                      shape: BoxShape.circle,
                      boxShadow: context.market.chipShadow,
                    ),
              child: AnimatedSwitcher(
                duration: AppMotion.of(context, AppMarket.heartPop),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: AppIcon(
                  AppGlyph.heart,
                  key: ValueKey(saved),
                  size: bare ? size : AppMarket.heartIcon,
                  color: saved ? context.market.saved : context.market.mark,
                  tint: saved ? 1 : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the ad says about its papers, or null.
String? marketplacePapers(Map<String, dynamic> listing) {
  final bill = listing['has_bill'] == true;
  final box = listing['has_box'] == true;
  return bill && box
      ? 'Bill + Box'
      : bill
      ? 'With bill'
      : box
      ? 'With box'
      : null;
}

/// The memory and the storage of an ad, as far as its name does not have them
/// already: "iPhone 13, 128 GB, Midnight" needs no second "128 GB".
String marketplaceSpec(Map<String, dynamic> listing) {
  String close(Object? words) =>
      '$words'.toLowerCase().replaceAll(RegExp(r'\s+'), '');
  final name = close(listing['title']);
  return [listing['ram'], listing['storage']]
      .where((value) => value != null && '$value'.trim().isNotEmpty)
      .map((value) => '$value'.trim())
      .where((value) {
        final part = close(value);
        // "8 GB" is not in "128 GB".
        return !RegExp('(?<![0-9.])${RegExp.escape(part)}').hasMatch(name);
      })
      .join(' · ');
}

/// The parts of a card in the order a screen reader goes through them, and all
/// of them before the next card. By their places on the screen it would hear the
/// heart of one card before the card.
class ReadInOrder extends StatelessWidget {
  final List<Widget> children;

  const ReadInOrder({super.key, required this.children});

  /// For one of [children]: which it is.
  static Widget part(int place, Widget child) =>
      Semantics(sortKey: OrdinalSortKey(place.toDouble()), child: child);

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    child: Stack(children: children),
  );
}

/// All that a card says about an ad, for a screen reader.
String marketplaceWords(Map<String, dynamic> listing) => [
  '${listing['title']}',
  inr(listing['price'] as num?),
  if (listing['state'] == 'sold') 'Sold',
  '${listing['condition_label'] ?? ''}'.trim(),
  if (listing['is_inspected'] == true) 'iCON inspected',
  marketplacePapers(listing) ?? '',
  marketplaceSpec(listing),
  '${listing['city'] ?? ''}'.trim(),
  (marketplaceDistanceText(listing['distance_km']) ?? '').replaceFirst(
    ' · ',
    '',
  ),
  timeAgo(listing['published_at'] as String?),
].where((words) => words.isNotEmpty).join(', ');

/// How high each line of a [ListingCard] comes out at this text size, so that a
/// row of cards can be given one height that holds every one of them.
class _CardLines {
  final double price;
  final double name;
  final double papers;
  final double foot;

  final int nameLines;

  /// Whether the town has a line of its own over the distance and the time.
  final bool tallFoot;

  const _CardLines._(
    this.price,
    this.name,
    this.papers,
    this.foot,
    this.nameLines,
    this.tallFoot,
  );

  factory _CardLines.of(BuildContext context, double width) {
    final text = context.text;
    final scaler = MediaQuery.textScalerOf(context);
    double line(TextStyle style) =>
        AppMarket.line(style, scaler).ceilToDouble();
    final foot = AppMarket.foot(text);
    final scale = scaler.scale(foot.fontSize!) / foot.fontSize!;
    final tall =
        width - AppMarket.cardSide * 2 < AppMarket.footRoom ||
        scale > AppMarket.footScale;
    final names = AppMarket.nameLines(scale);
    return _CardLines._(
      line(AppMarket.price(text)),
      line(AppMarket.name(text)) * names,
      line(AppMarket.papersWords(text)),
      line(foot) * (tall ? 2 : 1),
      names,
      tall,
    );
  }

  double get total =>
      AppMarket.photo +
      AppMarket.priceTop +
      price +
      AppMarket.nameTop +
      name +
      AppMarket.papersTop +
      papers +
      AppMarket.ruleTop +
      AppSize.hairline +
      AppMarket.footTop +
      foot +
      AppMarket.cardFoot;
}

/// Marketplace listing card showing seller photo, condition/inspected tags, price, and location.
///
/// A screen reader hears it once, as one thing, and then the heart.
class ListingCard extends StatelessWidget {
  final Map<String, dynamic> listing;
  final VoidCallback? onTap;

  const ListingCard({super.key, required this.listing, this.onTap});

  /// The height of a card this wide at the text size in [context]. It is the
  /// same for every ad, so a row of them lines up.
  static double extentFor(BuildContext context, {required double width}) =>
      _CardLines.of(context, width).total;

  @override
  Widget build(BuildContext context) {
    final l = listing;
    final sold = l['state'] == 'sold';
    final condition = '${l['condition_label'] ?? ''}'.trim();
    final photos = ((l['image_count'] ?? 0) as num).toInt();
    final inspected = l['is_inspected'] == true;
    final papers = marketplacePapers(l);
    final spec = marketplaceSpec(l);
    final town = '${l['city'] ?? ''}'.trim();
    final distance = marketplaceDistanceText(l['distance_km']) ?? '';
    final time = timeAgo(l['published_at'] as String?);

    return ReadInOrder(
      children: [
        Positioned.fill(
          child: ReadInOrder.part(
            0,
            AppPressableCard(
              onTap: onTap == null
                  ? null
                  : () {
                      AppHaptics.tap();
                      onTap!();
                    },
              semanticLabel: marketplaceWords(l),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: AppMarket.cardR,
                  boxShadow: context.market.cardShadow,
                ),
                child: ClipRRect(
                  borderRadius: AppMarket.cardR,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: AppMarket.photo,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ListingPicture(l['image'] as String?),
                            if (sold || condition.isNotEmpty)
                              Positioned(
                                top: AppMarket.pillAt,
                                left: AppMarket.pillAt,
                                // As far as the heart.
                                right: AppSize.minTap,
                                child: Align(
                                  alignment: Alignment.topLeft,
                                  child: sold
                                      ? const IconBadge.primary('Sold')
                                      : _ConditionPill(
                                          condition: l['condition'],
                                          label: condition,
                                        ),
                                ),
                              ),
                            if (inspected)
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
                            if (photos > 1 && !inspected)
                              Positioned(
                                right: AppMarket.pillAt,
                                bottom: AppMarket.pillAt,
                                child: _PhotoCount(photos),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppMarket.cardSide,
                          ),
                          child: LayoutBuilder(
                            builder: (context, box) => _words(
                              context,
                              box.maxWidth,
                              papers: papers,
                              spec: spec,
                              town: town,
                              distance: distance,
                              time: time,
                            ),
                          ),
                        ),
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
          child: ReadInOrder.part(1, SaveHeart(l['id'] as int)),
        ),
      ],
    );
  }

  Widget _words(
    BuildContext context,
    double room, {
    required String? papers,
    required String spec,
    required String town,
    required String distance,
    required String time,
  }) {
    final text = context.text;
    final lines = _CardLines.of(context, room + AppMarket.cardSide * 2);
    final name = AppMarket.name(text);
    final title = '${listing['title'] ?? ''}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppMarket.priceTop),
        SizedBox(
          height: lines.price,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              inr(listing['price'] as num?),
              maxLines: 1,
              style: AppMarket.price(text),
            ),
          ),
        ),
        const SizedBox(height: AppMarket.nameTop),
        SizedBox(
          height: lines.name,
          child: Text(
            title,
            maxLines: lines.nameLines,
            overflow: TextOverflow.ellipsis,
            textScaler: fitWords(
              context,
              labels: [title],
              style: name,
              room: room,
            ),
            style: name,
          ),
        ),
        const SizedBox(height: AppMarket.papersTop),
        SizedBox(
          height: lines.papers,
          child: papers == null && spec.isEmpty
              ? null
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (papers != null) ...[
                        const AppIcon(
                          AppGlyph.check,
                          size: AppMarket.papersIcon,
                          color: AppMarket.papers,
                        ),
                        const SizedBox(width: AppSpacing.s4),
                        Text(papers, style: AppMarket.papersWords(text)),
                      ],
                      if (spec.isNotEmpty)
                        Text(
                          papers == null ? spec : ' · $spec',
                          style: AppMarket.spec(text),
                        ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: AppMarket.ruleTop),
        SizedBox(
          height: AppSize.hairline,
          width: double.infinity,
          child: ColoredBox(color: context.market.rule),
        ),
        const SizedBox(height: AppMarket.footTop),
        SizedBox(
          height: lines.foot,
          child: _foot(
            context,
            room,
            tall: lines.tallFoot,
            town: town,
            distance: distance,
            time: time,
          ),
        ),
      ],
    );
  }

  /// The town and how far, and when. All three get a little smaller together
  /// when they do not fit; after that the town gives way, since the distance
  /// and the time cannot be guessed from their first letters.
  Widget _foot(
    BuildContext context,
    double room, {
    required bool tall,
    required String town,
    required String distance,
    required String time,
  }) {
    final style = AppMarket.foot(context.text);
    final scaler = MediaQuery.textScalerOf(context);
    final near = distance.replaceFirst(' · ', '');

    TextScaler fitted(double width, double least) {
      final fit = (room / (width + 1)).clamp(least, 1.0);
      final size = style.fontSize!;
      return fit == 1
          ? scaler
          : TextScaler.linear(scaler.scale(size) / size * fit);
    }

    double wide(String words) => labelWidth(context, words, style, scaler);
    Widget words(String words, TextScaler scaler) => Text(
      words,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textScaler: scaler,
      style: style,
    );

    if (tall) {
      final least = math.min(
        AppMarket.footLeast,
        AppMarket.shrink(style, scaler),
      );
      final when = [near, time].where((w) => w.isNotEmpty).join(' · ');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in [town, when])
            Expanded(child: words(line, fitted(wide(line), least))),
        ],
      );
    }

    final far = town.isEmpty ? near : distance;
    final gap = time.isEmpty ? 0.0 : AppMarket.footGap;
    final fit = fitted(
      wide('$town$far') + wide(time) + gap,
      AppMarket.footLeast,
    );
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(child: words(town, fit)),
              Text(far, maxLines: 1, textScaler: fit, style: style),
            ],
          ),
        ),
        SizedBox(width: gap),
        Text(time, maxLines: 1, textScaler: fit, style: style),
      ],
    );
  }
}

class _PhotoCount extends StatelessWidget {
  final int count;

  const _PhotoCount(this.count);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: AppPalette.navyWash54,
      borderRadius: BorderRadius.circular(IconRadius.sm),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.photo_library_outlined,
          size: 11,
          color: context.colors.textOnInverse,
        ),
        const SizedBox(width: 4),
        Text(
          '$count',
          style: IconType.badge.copyWith(
            fontSize: 10.5,
            color: context.colors.textOnInverse,
          ),
        ),
      ],
    ),
  );
}

/// How [ListingCard]s stand in a grid [width] wide.
SliverGridDelegate listingGrid(BuildContext context, double width) {
  final columns = AppMarket.columns(width);
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    mainAxisSpacing: AppMarket.gap,
    crossAxisSpacing: AppMarket.gap,
    mainAxisExtent: ListingCard.extentFor(
      context,
      width: (width - AppMarket.gap * (columns - 1)) / columns,
    ),
  );
}

/// Cards that are still coming, in the shape and the places of the real ones.
class ListingCardsLoading extends StatelessWidget {
  final int count;

  const ListingCardsLoading({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Finding phones',
    child: Shimmer(
      child: Padding(
        padding: AppSpacing.pageH,
        child: LayoutBuilder(
          builder: (context, box) => GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: listingGrid(context, box.maxWidth),
            itemCount: count,
            itemBuilder: (_, _) => ClipRRect(
              borderRadius: AppMarket.cardR,
              child: ColoredBox(
                color: context.colors.surface,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(
                      width: double.infinity,
                      height: AppMarket.photo,
                      radius: BorderRadius.zero,
                    ),
                    Padding(
                      padding: EdgeInsets.all(AppMarket.cardSide),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerLine(width: 76, height: 18),
                          SizedBox(height: AppSpacing.s8),
                          ShimmerLine(width: 130, height: 13),
                          SizedBox(height: AppSpacing.s8),
                          ShimmerLine(width: 84, height: 13),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
