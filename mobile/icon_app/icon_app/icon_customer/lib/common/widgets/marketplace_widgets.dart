import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/colors/legacy_colors.dart';
import '../../core/design.dart';
import '../../core/format.dart';
import '../../screens/login/login_screen.dart';
import '../../state/market_state.dart';
import 'common.dart';
import 'design/icon_primitives.dart';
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
  if (!opened) {
    messenger?.showSnackBar(
      const SnackBar(content: Text('Could not open directions')),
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
      color: LegacyColors.imageBackground,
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
      color: LegacyColors.primary,
      borderRadius: BorderRadius.circular(IconRadius.sm),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.verified_rounded,
          size: compact ? 11 : 14,
          color: LegacyColors.accent,
        ),
        SizedBox(width: compact ? 4 : 6),
        Text(
          'iCON inspected',
          style: IconType.badge.copyWith(
            color: LegacyColors.white,
            fontSize: compact ? 9.5 : 12,
            letterSpacing: -0.1,
          ),
        ),
      ],
    ),
  );
}

class _ConditionTag extends StatelessWidget {
  final String label;

  const _ConditionTag(this.label);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: LegacyColors.white.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(IconRadius.sm),
      border: Border.all(color: LegacyColors.border),
    ),
    child: Text(
      label,
      style: IconType.badge.copyWith(
        fontSize: 10.5,
        color: LegacyColors.textPrimary,
      ),
    ),
  );
}

/// Heart toggle wired directly to [MarketState] saved state.
class SaveHeart extends StatelessWidget {
  final int listingId;
  final bool dark;

  const SaveHeart(this.listingId, {super.key, this.dark = false});

  @override
  Widget build(BuildContext context) {
    final saved = context.select<MarketState, bool>(
      (m) => m.isSaved(listingId),
    );
    return Material(
      color: dark
          ? LegacyColors.black.withValues(alpha: 0.35)
          : LegacyColors.white.withValues(alpha: 0.94),
      shape: CircleBorder(
        side: dark
            ? BorderSide.none
            : const BorderSide(color: LegacyColors.border),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () async {
          AppHaptics.tap();
          if (!await ensureLoggedIn(context) || !context.mounted) return;
          context.read<MarketState>().toggleSaved(listingId);
        },
        child: SizedBox(
          width: 30,
          height: 30,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: Icon(
              saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              key: ValueKey(saved),
              size: 16,
              color: saved
                  ? LegacyColors.error
                  : (dark ? LegacyColors.white : LegacyColors.primary),
            ),
          ),
        ),
      ),
    );
  }
}

/// Marketplace listing card showing seller photo, condition/inspected tags, price, and location.
class ListingCard extends StatelessWidget {
  final Map<String, dynamic> listing;
  final VoidCallback? onTap;

  const ListingCard({super.key, required this.listing, this.onTap});

  static const gridExtent = 308.0;

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final l = listing;
    final sold = l['state'] == 'sold';
    final id = l['id'] as int;
    final photoCount = (l['image_count'] ?? 0) as num;
    final inspected = l['is_inspected'] == true;
    final hasBill = l['has_bill'] == true;
    final hasBox = l['has_box'] == true;
    final trustLabel = hasBill && hasBox
        ? 'Bill + Box'
        : hasBill
        ? 'With bill'
        : hasBox
        ? 'With box'
        : null;
    final ram = l['ram'] != null && '${l['ram']}'.trim().isNotEmpty
        ? '${l['ram']}'.trim()
        : null;
    final storage = l['storage'] != null && '${l['storage']}'.trim().isNotEmpty
        ? '${l['storage']}'.trim()
        : null;
    final specText = [ram, storage].whereType<String>().join(' · ');

    return IconCard(
      padding: const EdgeInsets.all(IconSpace.sm),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: d.imageBackground,
                borderRadius: BorderRadius.circular(IconRadius.md),
                border: Border.all(color: d.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ListingPhoto(
                      l['image'] as String?,
                      radius: BorderRadius.zero,
                    ),
                  ),
                  Positioned(
                    top: 6,
                    left: 6,
                    child: sold
                        ? const IconBadge.primary('Sold')
                        : _ConditionTag('${l['condition_label']}'),
                  ),
                  Positioned(top: 6, right: 6, child: SaveHeart(id)),
                  if (inspected)
                    const Positioned(
                      left: 6,
                      bottom: 6,
                      child: InspectedBadge(),
                    ),
                  if (photoCount > 1 && !inspected)
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: LegacyColors.scrimDark,
                          borderRadius: BorderRadius.circular(IconRadius.sm),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.photo_library_outlined,
                              size: 11,
                              color: LegacyColors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${photoCount.toInt()}',
                              style: IconType.badge.copyWith(
                                fontSize: 10.5,
                                color: LegacyColors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: IconSpace.sm),
          Text(
            inr(l['price'] as num?),
            style: IconType.price.copyWith(
              fontSize: 17.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${l['title']}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: IconType.product.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
          if (specText.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              specText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: IconType.caption.copyWith(
                fontSize: 11.5,
                color: LegacyColors.textSecondary,
              ),
            ),
          ],
          if (trustLabel != null) ...[
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: LegacyColors.accentSoft,
                borderRadius: BorderRadius.circular(IconRadius.sm),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_rounded,
                    size: 11.5,
                    color: LegacyColors.primary,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    trustLabel,
                    style: IconType.badge.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: LegacyColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.place_outlined,
                size: 12,
                color: LegacyColors.textSecondary,
              ),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  '${l['city']}${marketplaceDistanceText(l['distance_km']) ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: IconType.caption.copyWith(fontSize: 11, height: 1.2),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                timeAgo(l['published_at'] as String?),
                style: IconType.caption.copyWith(
                  fontSize: 11,
                  color: LegacyColors.textSecondary,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
