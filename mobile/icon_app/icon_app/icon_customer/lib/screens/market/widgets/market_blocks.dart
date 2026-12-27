import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../state/market_state.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';
import '../market_view_model.dart';

/// "near you", "in Alappuzha", "in All India".
String marketWhere(MarketState market) =>
    market.placeLabel == 'Near you' ? 'near you' : 'in ${market.placeLabel}';

/// How many phones, their order, and the switch between the list and the map.
///
/// The number is of the phones loaded so far, with a plus while there are more:
/// the server does not say how many there are in all.
class MarketCountLine extends StatelessWidget {
  final BrowseListingsViewModel state;
  final MarketState market;
  final bool mapMode;
  final ValueChanged<bool> onMode;

  const MarketCountLine({
    super.key,
    required this.state,
    required this.market,
    required this.mapMode,
    required this.onMode,
  });

  String get _count {
    // Counts what the grid under this line shows: your own ads are in their own
    // section above it, not in the grid.
    final count = state.othersItems.length;
    if (state.loading && count == 0) return 'Finding phones';
    // Not read, which is not the same as none.
    if (state.error != null && count == 0) return 'Phones';
    final more = state.hasMore && state.error == null && count > 0 ? '+' : '';
    return '$count$more ${count == 1 && more.isEmpty ? 'phone' : 'phones'}';
  }

  String get _order => state.sortLabel.replaceFirst(RegExp(r' first$'), '');

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final where = ' ${marketWhere(market)}';
    final count = Text.rich(
      TextSpan(
        text: _count,
        style: AppMarket.count(text),
        children: [TextSpan(text: where, style: AppMarket.countPlace(text))],
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );

    return LayoutBuilder(
      builder: (context, box) {
        final scaler = MediaQuery.textScalerOf(context);
        final words =
            labelWidth(context, _count, AppMarket.count(text), scaler) +
            labelWidth(context, where, AppMarket.countPlace(text), scaler);
        final sort =
            labelWidth(context, _order, AppMarket.sort(text), scaler) +
            AppMarket.sortIcon +
            AppSpacing.s4 * 2 +
            AppSpacing.s4 * 2;
        final right = sort + AppSpacing.s4 + MarketViewSwitch.width;

        final controls = Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Flexible(child: _sort(context)),
            const SizedBox(width: AppSpacing.s4),
            MarketViewSwitch(mapMode: mapMode, onChanged: onMode),
          ],
        );
        if (words * AppMarket.countLeast + AppSpacing.s4 + right <=
            box.maxWidth) {
          return SizedBox(
            height: AppMarket.barRow,
            child: Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: count,
                  ),
                ),
                SizedBox(width: right, child: controls),
              ],
            ),
          );
        }
        // The two do not fit side by side: a long town, or large text.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.s8),
            count,
            Row(
              children: [
                Expanded(
                  child: Transform.translate(
                    offset: const Offset(-AppSpacing.s4, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _sort(context),
                    ),
                  ),
                ),
                MarketViewSwitch(mapMode: mapMode, onChanged: onMode),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _sort(BuildContext context) => PopupMenuButton<String>(
    initialValue: state.sort,
    tooltip: 'Sort',
    position: PopupMenuPosition.under,
    color: context.colors.surface,
    shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonR),
    onSelected: state.setSort,
    itemBuilder: (_) => [
      if (market.hasPlace)
        for (final e in BrowseListingsViewModel.nearestSort.entries)
          PopupMenuItem(value: e.key, child: Text(e.value)),
      for (final e in BrowseListingsViewModel.baseSorts.entries)
        PopupMenuItem(value: e.key, child: Text(e.value)),
    ],
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppMarket.barRow),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              AppGlyph.sort,
              size: AppMarket.sortIcon,
              color: context.market.mark,
            ),
            const SizedBox(width: AppSpacing.s4),
            Flexible(
              child: Text(
                _order,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppMarket.sort(context.text),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The list or the map.
class MarketViewSwitch extends StatelessWidget {
  final bool mapMode;
  final ValueChanged<bool> onChanged;

  /// As high as the search it stands beside, over the map.
  final bool tall;

  const MarketViewSwitch({
    super.key,
    required this.mapMode,
    required this.onChanged,
    this.tall = false,
  });

  static const width =
      AppMarket.switchPad * 2 + AppMarket.switchSegmentWidth * 2;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: AppMarket.barRow,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          height:
              (tall
                  ? AppMarket.mapSwitchHeight
                  : AppMarket.switchSegmentHeight) +
              AppMarket.switchPad * 2,
          padding: const EdgeInsets.all(AppMarket.switchPad),
          decoration: BoxDecoration(
            color: context.market.switchGround,
            borderRadius: AppRadius.chipR,
          ),
          child: AnimatedAlign(
            duration: AppMotion.of(context, AppMotion.standard),
            curve: AppMotion.curve,
            alignment: mapMode ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: AppMarket.switchSegmentWidth,
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: AppRadius.chipR,
              ),
            ),
          ),
        ),
        Row(
          children: [
            Expanded(child: _side(context, AppGlyph.grid, 'List', map: false)),
            Expanded(child: _side(context, AppGlyph.map, 'Map', map: true)),
          ],
        ),
      ],
    ),
  );

  Widget _side(
    BuildContext context,
    AppGlyph glyph,
    String name, {
    required bool map,
  }) {
    final open = map == mapMode;
    return MergeSemantics(
      child: Semantics(
        selected: open,
        child: AppPressable(
          onTap: () {
            if (open) return;
            AppHaptics.tap();
            onChanged(map);
          },
          semanticLabel: name,
          enforceMinTap: false,
          child: SizedBox(
            height: AppMarket.barRow,
            child: Center(
              child: AppIcon(
                glyph,
                size: AppMarket.switchIcon,
                color: open ? context.market.orange : context.market.quiet,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Save alert and Clear all, while a search or a filter is on.
class MarketAlertLine extends StatelessWidget {
  final VoidCallback onSave;
  final VoidCallback onClear;

  const MarketAlertLine({
    super.key,
    required this.onSave,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.s20,
    children: [
      AppPressable(
        onTap: onSave,
        semanticLabel: 'Save alert',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              AppGlyph.bell,
              size: AppMarket.alertIcon,
              color: context.market.alert,
            ),
            const SizedBox(width: AppMarket.alertGap),
            Text(
              'Save alert',
              style: AppMarket.alertWords(context.text, context.market.alert),
            ),
          ],
        ),
      ),
      AppPressable(
        onTap: onClear,
        semanticLabel: 'Clear all',
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text('Clear all', style: AppMarket.clear(context.text)),
        ),
      ),
    ],
  );
}

/// ─────────────────────────────────────────────────────────────────────────────
/// The invitation to sell, after the first four phones.
///
/// The two people stand on the foot of the card and are cut by it. Where the
/// words need their room — large text, a narrow phone — they get smaller, and
/// after that they stand under the words.
/// ─────────────────────────────────────────────────────────────────────────────
class MarketSellCard extends StatelessWidget {
  final VoidCallback onPost;

  const MarketSellCard({super.key, required this.onPost});

  static const _title = 'Sell your phone here';
  static const _text = 'Posting is free.';
  static const _button = 'Post an ad';

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return Container(
      clipBehavior: Clip.antiAlias,
      constraints: const BoxConstraints(minHeight: AppMarket.sellHeight),
      decoration: BoxDecoration(
        gradient: context.market.sellGround,
        borderRadius: AppMarket.blockR,
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final scaler = MediaQuery.textScalerOf(context);
          final size = (box.maxWidth / AppMarket.sellWidth).clamp(0.0, 1.0);
          final title = AppMarket.sellTitle(text);
          final beside =
              box.maxWidth -
              AppMarket.sellPad.left -
              AppMarket.sellPeople * size -
              AppSpacing.s4;
          final fits =
              linesOf(context, _title, title, width: beside, max: 3) <= 2 &&
              linesOf(
                    context,
                    _text,
                    AppMarket.sellText(text),
                    width: beside,
                    max: 2,
                  ) ==
                  1 &&
              labelWidth(
                        context,
                        _button,
                        AppMarket.button(text, context.market.onFill),
                        scaler,
                      ) +
                      AppMarket.sellButtonPad.horizontal <=
                  beside;

          final words = Padding(
            padding: AppMarket.sellPad,
            child: SizedBox(
              width: fits
                  ? beside
                  : box.maxWidth - AppMarket.sellPad.left - AppSpacing.s16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(header: true, child: Text(_title, style: title)),
                  const SizedBox(height: AppMarket.sellTextTop),
                  Text(_text, style: AppMarket.sellText(text)),
                  const SizedBox(height: AppMarket.sellButtonTop),
                  MarketPillButton(label: _button, onTap: onPost),
                ],
              ),
            ),
          );
          final people = _People(size: size);
          if (fits) {
            return Stack(
              children: [
                Positioned.fill(child: people),
                words,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              words,
              SizedBox(
                height:
                    (AppMarket.sellHeight - AppMarket.sellPictureTop) * size,
                width: double.infinity,
                child: ClipRect(child: people),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _People extends StatelessWidget {
  final double size;

  const _People({required this.size});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final top = box.maxHeight - AppMarket.sellHeight * size;
      final radius = AppMarket.sellLightRadius * size;
      final picture = AppMarket.sellPicture * size;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: AppMarket.sellLightAt.dx * size - radius,
            top: top + AppMarket.sellLightAt.dy * size - radius,
            width: radius * 2,
            height: radius * 2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.market.sellLight,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: -AppMarket.sellPictureOut * size,
            top: top + AppMarket.sellPictureTop * size,
            width: picture.width,
            height: picture.height,
            child: _Drawing('welcome_3', width: picture.width),
          ),
        ],
      );
    },
  );
}

/// One of the welcome screens' pictures, read no larger than it is drawn.
class _Drawing extends StatelessWidget {
  final String name;
  final double width;

  const _Drawing(this.name, {required this.width});

  @override
  Widget build(BuildContext context) => Image(
    image: ResizeImage(
      AssetImage('assets/illustrations/welcome/$name.webp'),
      width: (width * MediaQuery.devicePixelRatioOf(context)).round(),
    ),
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
}

/// A round dark blue button as wide as its word.
class MarketPillButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const MarketPillButton({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onTap,
    semanticLabel: label,
    enforceMinTap: false,
    child: Container(
      constraints: const BoxConstraints(minHeight: AppMarket.sellButton),
      padding: AppMarket.sellButtonPad,
      decoration: BoxDecoration(
        color: context.market.fill,
        borderRadius: AppRadius.chipR,
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          label,
          maxLines: 1,
          style: AppMarket.button(context.text, context.market.onFill),
        ),
      ),
    ),
  );
}

/// Three things to remember before paying a stranger.
///
/// White in the list. With a [ground] it is the card on the page of one ad, where
/// the advice is said in full: the shield stands beside the first lines of it, and
/// above it where the words are large.
class MarketSafetyCard extends StatelessWidget {
  final List<String> lines;
  final LinearGradient? ground;

  const MarketSafetyCard({super.key, this.lines = _short, this.ground});

  static const _short = [
    'Meet in a public place',
    'Check the phone before paying',
    'Never pay in advance',
  ];

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final full = ground != null;
    final picture = full ? AppListing.safePicture : AppMarket.safePicture;
    final shield = SizedBox.fromSize(
      size: picture,
      child: _Drawing('item_shield', width: picture.width),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text('Buy safely', style: AppMarket.safeTitle(text)),
        ),
        for (final line in lines)
          Padding(
            padding: EdgeInsets.only(
              top: full ? AppListing.safeLineGap : AppMarket.safeLineTop,
            ),
            child: _line(context, line),
          ),
      ],
    );
    final style = AppMarket.safeText(text);
    final large =
        full &&
        AppMarket.shrink(style, MediaQuery.textScalerOf(context)) <
            1 / AppRepair.roomyScale;

    return Container(
      padding: AppMarket.safePad,
      decoration: BoxDecoration(
        color: full ? null : context.colors.surface,
        gradient: ground,
        borderRadius: full ? AppListing.safeR : AppMarket.blockR,
        boxShadow: full ? null : context.market.cardShadow,
      ),
      child: large
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [shield, words],
            )
          : Row(
              crossAxisAlignment: full
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                full
                    ? Padding(
                        padding: const EdgeInsets.only(
                          top: AppListing.safePictureTop,
                        ),
                        child: shield,
                      )
                    : shield,
                const SizedBox(width: AppMarket.safeGap),
                Expanded(child: words),
              ],
            ),
    );
  }

  Widget _line(BuildContext context, String line) {
    final style = AppMarket.safeText(context.text);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: AppMarket.line(style, MediaQuery.textScalerOf(context)),
          child: AppIcon(
            AppGlyph.check,
            size: AppMarket.safeTick,
            color: ground == null
                ? context.market.orange
                : AppListing.papersMark,
          ),
        ),
        const SizedBox(width: AppSpacing.s8),
        Expanded(child: Text(line, style: style)),
      ],
    );
  }
}
