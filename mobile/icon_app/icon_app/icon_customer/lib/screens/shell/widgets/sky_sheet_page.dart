import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../common/widgets/design/header_art.dart';
import '../../../core/di/service_locator.dart';
import '../../../state/store_header.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import 'market_sky.dart';
import 'service_bar.dart';

/// What is drawn on the sky: the words, the marks beside them, and whether the
/// sky under them is a light one.
typedef SkyInk = ({Color words, Color marks, bool light});

/// What is written on the sky of [look]: in the colour of the header, or light on
/// a dark one and on none.
SkyInk skyInkOf(BuildContext context, HeaderLook? look) {
  final light = MarketSky.isLight(look);
  final onDark = context.colors.textOnInverse;
  return (
    words: look?.text ?? (light ? AppMarket.ink(context.text) : onDark),
    marks: look?.text ?? (light ? context.market.mark : onDark),
    light: light,
  );
}

typedef SkyPart = Widget Function(BuildContext context, SkyInk ink);

/// ─────────────────────────────────────────────────────────────────────────────
/// A page with its name on the sky of the shop's header, and [child] on a sheet
/// over the foot of it: the pages after the Repair tab, and the cart.
///
/// The top stays while the page scrolls. With a dark header, and with none, the
/// words on it are light.
/// ─────────────────────────────────────────────────────────────────────────────
class SkySheetPage extends StatelessWidget {
  /// The name of the page, a [SkyTitle], beside the Back button.
  final SkyPart title;

  /// At the end of the row of the name, and under that row.
  final SkyPart? beside;
  final SkyPart? below;

  /// Between [beside] and the edge of the page.
  final double besideEnd;

  /// Between the Back button and [title], and under the last row of the top.
  final double backGap;
  final double foot;

  final Widget child;

  /// The bar at the foot of the page.
  final Widget? bar;

  const SkySheetPage({
    super.key,
    required this.title,
    this.beside,
    this.below,
    this.besideEnd = AppSpacing.page,
    this.backGap = AppRepair.backGap,
    this.foot = AppRepair.topFoot,
    required this.child,
    this.bar,
  });

  /// The margins of what is on the sheet; wider beside the camera of a phone on
  /// its side.
  static EdgeInsets sides(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    return EdgeInsets.only(
      left: AppSpacing.page + inset.left,
      right: AppSpacing.page + inset.right,
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: resolve<StoreHeader>(),
    builder: (context, header, sheet) {
      final look = headerLookOf(header, context.colors);
      final light = MarketSky.isLight(look);
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: (light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
            .copyWith(statusBarColor: AppPalette.transparent),
        child: Scaffold(
          backgroundColor: context.market.ground,
          bottomNavigationBar: bar,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    // The sheet stands over the foot of it.
                    bottom: -AppRepair.sheetRadius,
                    child: HeaderSky(
                      look: look,
                      ground: AppMasthead.behindTabs(context.colors),
                      topInset: MediaQuery.paddingOf(context).top,
                    ),
                  ),
                  _top(context, skyInkOf(context, look)),
                ],
              ),
              Expanded(child: sheet!),
            ],
          ),
        ),
      );
    },
    child: ClipRRect(
      borderRadius: AppRepair.sheetR,
      child: ColoredBox(color: context.market.ground, child: child),
    ),
  );

  Widget _top(BuildContext context, SkyInk ink) {
    final inset = MediaQuery.paddingOf(context);
    const out = (AppSize.minTap - AppRepair.back) / 2;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppMasthead.maxTextScale,
      child: Builder(
        builder: (context) => Padding(
          padding: EdgeInsets.fromLTRB(
            inset.left,
            inset.top + AppRepair.topPad - out,
            inset.right,
            foot,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const SizedBox(width: AppRepair.backSide - out),
                  const SkyBack(),
                  SizedBox(width: backGap - out),
                  Expanded(child: title(context, ink)),
                  ?beside?.call(context, ink),
                  SizedBox(width: besideEnd),
                ],
              ),
              ?below?.call(context, ink),
            ],
          ),
        ),
      ),
    );
  }
}

/// The round Back button on a sky.
class SkyBack extends StatelessWidget {
  const SkyBack({super.key});

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: () => Navigator.maybePop(context),
    semanticLabel: 'Back',
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Container(
        width: AppRepair.back,
        height: AppRepair.back,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppRepair.backGround,
          shape: BoxShape.circle,
        ),
        child: AppIcon(
          AppGlyph.arrowLeft,
          size: AppSize.icon,
          color: AppMarket.ink(context.text),
        ),
      ),
    ),
  );
}

/// The name of a [SkySheetPage], with [under] close to it on a line of its own.
class SkyTitle extends StatelessWidget {
  final String title;
  final String? under;
  final SkyInk ink;

  const SkyTitle(this.title, {super.key, this.under, required this.ink});

  @override
  Widget build(BuildContext context) {
    final style = AppRepair.pageTitle(context.text, ink.words);
    final name = Semantics(
      header: true,
      // Whole on its one line, also in large text.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          maxLines: 1,
          style: under == null ? style : AppRepair.pageTitleClose(style),
        ),
      ),
    );
    if (under == null) return name;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        name,
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            under!,
            maxLines: 1,
            style: AppRepair.stepWords(
              context.text,
              ink.words.withValues(alpha: AppRepair.stepQuiet),
            ),
          ),
        ),
      ],
    );
  }
}
