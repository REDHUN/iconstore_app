import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../market/widgets/market_filter_bar.dart' show MarketSheetHandle;

const _reasons = [
  'Looks like a fake or stolen phone',
  'Wrong price or details',
  'Seller not responding',
  'Spam or duplicate ad',
];

/// Asks what is wrong with the ad. Null when the buyer closes the sheet.
Future<String?> pickReportReason(BuildContext context) =>
    showModalBottomSheet<String>(
      context: context,
      backgroundColor: context.colors.surface,
      isScrollControlled: true,
      showDragHandle: false,
      useSafeArea: true,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(borderRadius: AppMarket.sheetR),
      builder: (_) => const _Reasons(),
    );

class _Reasons extends StatelessWidget {
  const _Reasons();

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const MarketSheetHandle(),
          Flexible(
            child: SingleChildScrollView(
              padding: AppListing.reportPad,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Report this ad',
                      style: AppMarket.sheetTitle(text),
                    ),
                  ),
                  const SizedBox(height: AppListing.reportTextTop),
                  Text(
                    'iCON reviews every report.',
                    style: AppMarket.hint(text),
                  ),
                  const SizedBox(height: AppListing.reportRowsTop),
                  for (final (i, reason) in _reasons.indexed) ...[
                    if (i > 0) const SizedBox(height: AppListing.reportRowGap),
                    _row(context, reason),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String reason) => AppPressable(
    onTap: () => Navigator.pop(context, reason),
    semanticLabel: reason,
    child: Container(
      constraints: const BoxConstraints(minHeight: AppListing.reportRow),
      padding: AppListing.reportRowPad,
      decoration: BoxDecoration(
        color: AppListing.tile(context.colors),
        borderRadius: AppListing.reportRowR,
      ),
      child: Row(
        children: [
          Expanded(child: Text(reason, style: AppListing.reason(context.text))),
          const SizedBox(width: AppSpacing.s8),
          AppIcon(
            AppGlyph.chevronRight,
            size: AppListing.reportIcon,
            color: context.market.quiet,
          ),
        ],
      ),
    ),
  );
}

/// "Report this ad", under everything else on the page.
class ListingReportButton extends StatelessWidget {
  final VoidCallback onTap;

  const ListingReportButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => Center(
    child: AppPressable(
      onTap: onTap,
      semanticLabel: 'Report this ad',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(
            AppGlyph.flag,
            size: AppListing.reportIcon,
            color: context.market.quiet,
          ),
          const SizedBox(width: AppListing.reportGap),
          Flexible(
            child: Text(
              'Report this ad',
              style: AppListing.report(context.text),
            ),
          ),
        ],
      ),
    ),
  );
}
