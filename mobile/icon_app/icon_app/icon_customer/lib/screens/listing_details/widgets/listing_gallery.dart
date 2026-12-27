import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../core/design.dart';
import '../../../state/market_state.dart';
import '../../../theme/theme.dart';
import '../../login/login_screen.dart';

/// Top photo gallery with page dots, fullscreen viewer, save heart, and report trigger.
class ListingGallery extends StatelessWidget {
  final int listingId;
  final Map<String, dynamic> listing;
  final int activeIndex;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onReport;

  const ListingGallery({
    super.key,
    required this.listingId,
    required this.listing,
    required this.activeIndex,
    required this.onPageChanged,
    required this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    final images = ((listing['images'] as List?) ?? const []).cast<Map>();
    final top = MediaQuery.of(context).padding.top;

    return SizedBox(
      height: 340 + top,
      child: Stack(
        children: [
          Positioned.fill(
            child: images.isEmpty
                ? const ListingPhoto(null, radius: BorderRadius.zero)
                : PageView.builder(
                    itemCount: images.length,
                    onPageChanged: onPageChanged,
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PhotoViewerScreen(
                            urls: [for (final m in images) '${m['url']}'],
                            initial: i,
                          ),
                        ),
                      ),
                      child: ListingPhoto(
                        '${images[i]['url']}',
                        radius: BorderRadius.zero,
                      ),
                    ),
                  ),
          ),
          // The photo is full-bleed on purpose, which puts the clock and the
          // battery on top of whatever a seller happened to photograph.
          // They were legible against the pale studio shots in the demo data
          // and would have disappeared against a dark one. This scrim only
          // covers the status bar and the control row, and fades out before
          // the photo proper.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: top + IconSize.minTap + IconSpace.lg,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      context.colors.textPrimary.withValues(alpha: 0.28),
                      AppPalette.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: top + 12,
            left: 20,
            right: 20,
            child: Row(
              children: [
                CircleIconButton(
                  Icons.arrow_back,
                  tooltip: 'Back',
                  onTap: () => Navigator.maybePop(context),
                ),
                const Spacer(),
                if (listing['is_mine'] != true) ...[
                  _ListingSaveButton(listingId: listingId),
                  const SizedBox(width: 8),
                  CircleIconButton(
                    Icons.flag_outlined,
                    tooltip: 'Report',
                    onTap: onReport,
                  ),
                ],
              ],
            ),
          ),
          if (images.length > 1)
            Positioned(
              bottom: 14,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < images.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == activeIndex ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == activeIndex
                            ? context.colors.surface
                            : AppPalette.white60,
                        borderRadius: BorderRadius.circular(3),
                        boxShadow: const [
                          BoxShadow(
                            color: AppPalette.navyWash26,
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ListingSaveButton extends StatelessWidget {
  final int listingId;

  const _ListingSaveButton({required this.listingId});

  @override
  Widget build(BuildContext context) {
    final saved = context.select<MarketState, bool>(
      (m) => m.isSaved(listingId),
    );
    return CircleIconButton(
      saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      tooltip: saved ? 'Saved' : 'Save this phone',
      onTap: () async {
        if (!await ensureLoggedIn(context) || !context.mounted) return;
        context.read<MarketState>().toggleSaved(listingId);
      },
    );
  }
}

class PhotoViewerScreen extends StatelessWidget {
  final List<String> urls;
  final int initial;

  const PhotoViewerScreen({
    super.key,
    required this.urls,
    required this.initial,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colors.textPrimary,
    body: Stack(
      children: [
        PageView.builder(
          controller: PageController(initialPage: initial),
          itemCount: urls.length,
          itemBuilder: (_, i) => InteractiveViewer(
            child: Center(
              child: Image(image: CachedNetworkImageProvider(urls[i])),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 12,
          left: 20,
          child: CircleIconButton(
            Icons.close,
            dark: true,
            tooltip: 'Close photo',
            onTap: () => Navigator.pop(context),
          ),
        ),
      ],
    ),
  );
}
