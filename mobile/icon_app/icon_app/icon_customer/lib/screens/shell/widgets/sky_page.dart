import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../common/widgets/design/header_art.dart';
import '../../../core/di/service_locator.dart';
import '../../../state/store_header.dart';
import '../../../theme/theme.dart';
import 'market_sky.dart';
import 'sky_sheet_page.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// A page that starts on the sky of the shop's header and scrolls with it: Account,
/// and the first page of selling a phone.
/// ─────────────────────────────────────────────────────────────────────────────
class SkyPage extends StatefulWidget {
  /// How high what stands on the sky is, under the clock. With a dark header a
  /// dark ground goes [darkUnder] further.
  final double Function(BuildContext context, SkyInk ink) topHeight;
  final double darkUnder;

  /// The list of the page. It scrolls with the controller it is given.
  final Widget Function(
    BuildContext context,
    SkyInk ink,
    ScrollController scroll,
  )
  list;

  const SkyPage({
    super.key,
    required this.topHeight,
    required this.darkUnder,
    required this.list,
  });

  /// Whether there is a page to go back to: this one was opened from it, and is
  /// not one of the bar at the foot.
  static bool canGoBack(BuildContext context) =>
      ModalRoute.of(context)?.canPop ?? false;

  @override
  State<SkyPage> createState() => _SkyPageState();
}

class _SkyPageState extends State<SkyPage> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: resolve<StoreHeader>(),
    builder: (context, header, _) {
      final look = headerLookOf(header, context.colors);
      final ink = skyInkOf(context, look);
      final top = MediaQuery.paddingOf(context).top;
      final height = widget.topHeight(context, ink);

      return Scaffold(
        backgroundColor: context.market.ground,
        body: AnimatedBuilder(
          animation: _scroll,
          builder: (context, page) {
            // The name of the page has gone up behind the clock.
            final offset = _scroll.hasClients ? _scroll.offset : 0.0;
            final gone = ((offset - height) / AppAccount.clockFade).clamp(
              0.0,
              1.0,
            );
            return AnnotatedRegion<SystemUiOverlayStyle>(
              // The clock and the signal: dark on a light sky and on the page.
              value:
                  (ink.light || gone > 0.5
                          ? SystemUiOverlayStyle.dark
                          : SystemUiOverlayStyle.light)
                      .copyWith(statusBarColor: AppPalette.transparent),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  page!,
                  // Nothing scrolls through the clock.
                  if (gone > 0)
                    Align(
                      alignment: Alignment.topCenter,
                      child: ColoredBox(
                        color: context.market.ground.withValues(alpha: gone),
                        child: SizedBox(width: double.infinity, height: top),
                      ),
                    ),
                ],
              ),
            );
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              PageSky(
                look: look,
                scroll: _scroll,
                darkFoot: top + height + widget.darkUnder,
              ),
              widget.list(context, ink, _scroll),
            ],
          ),
        ),
      );
    },
  );
}
