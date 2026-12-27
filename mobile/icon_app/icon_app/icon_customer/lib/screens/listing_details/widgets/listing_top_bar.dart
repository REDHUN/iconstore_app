import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';

/// Back, the heart and the flag, over the photo and on the white bar.
///
/// The price and the name come between them once the sheet is under the bar, when
/// the ones on the page have gone.
class ListingTopBar extends StatelessWidget {
  final bool solid;

  /// Empty while the ad is on its way.
  final String price;
  final String title;

  /// Null when it cannot be saved or reported: on your own ad, and before there
  /// is one.
  final int? listingId;
  final VoidCallback? onReport;

  const ListingTopBar({
    super.key,
    required this.solid,
    this.price = '',
    this.title = '',
    this.listingId,
    this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    return Padding(
      padding: EdgeInsets.only(
        left: AppListing.barSide + inset.left,
        right: AppListing.barSide + inset.right,
      ),
      child: Row(
        children: [
          _Round(
            solid: solid,
            child: _button(
              context,
              AppGlyph.arrowLeft,
              'Back',
              () => Navigator.maybePop(context),
            ),
          ),
          const SizedBox(width: AppListing.barGap),
          Expanded(
            child: AnimatedOpacity(
              opacity: solid ? 1 : 0,
              duration: AppMotion.of(context, AppListing.bar),
              child: ExcludeSemantics(excluding: !solid, child: _words()),
            ),
          ),
          const SizedBox(width: AppListing.barGap),
          if (listingId case final id?)
            _Round(
              solid: solid,
              child: SaveHeart(id, bare: true, size: AppListing.barIcon),
            ),
          if (onReport != null)
            _Round(
              solid: solid,
              child: _button(context, AppGlyph.flag, 'Report', onReport!),
            ),
        ],
      ),
    );
  }

  Widget _button(
    BuildContext context,
    AppGlyph glyph,
    String label,
    VoidCallback onTap,
  ) => AppPressable(
    onTap: () {
      AppHaptics.tap();
      onTap();
    },
    semanticLabel: label,
    child: Center(
      child: AppIcon(
        glyph,
        size: AppListing.barIcon,
        color: context.market.mark,
      ),
    ),
  );

  Widget _words() => MediaQuery.withClampedTextScaling(
    maxScaleFactor: AppListing.barMostText,
    child: LayoutBuilder(
      builder: (context, box) {
        final name = AppListing.barTitle(context.text);
        // A long name is first drawn no larger than usual, and only then cut.
        final fits = fitLabels(
          context,
          labels: [title],
          style: name,
          room: box.maxWidth,
        );
        final small = fits.scale(name.fontSize!) < name.fontSize!;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                price,
                maxLines: 1,
                style: AppListing.barPrice(context.text),
              ),
            ),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: small ? TextScaler.noScaling : fits,
              style: name,
            ),
          ],
        );
      },
    ),
  );
}

/// The white circle behind a button over the photo: drawn at 44, tapped at 48. The
/// white bar needs none.
class _Round extends StatelessWidget {
  final bool solid;
  final Widget child;

  const _Round({required this.solid, required this.child});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: AppSize.minTap,
    child: Stack(
      alignment: Alignment.center,
      children: [
        AnimatedOpacity(
          opacity: solid ? 0 : AppListing.barDiscStrength,
          duration: AppMotion.of(context, AppListing.bar),
          child: Container(
            width: AppListing.barDisc,
            height: AppListing.barDisc,
            decoration: BoxDecoration(
              color: context.colors.surface,
              shape: BoxShape.circle,
            ),
          ),
        ),
        child,
      ],
    ),
  );
}
