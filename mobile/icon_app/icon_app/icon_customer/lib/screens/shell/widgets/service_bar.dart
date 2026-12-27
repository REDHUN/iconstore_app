import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../common/widgets/design/header_art.dart';
import '../../../common/widgets/design/icon_collapsing_header.dart';
import '../../../common/widgets/design/icon_navigation.dart';
import '../../../core/di/service_locator.dart';
import '../../../state/store_header.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// The Store / Marketplace / Repair tabs above Repair, and above the chats, ads
/// and saved phones of the classic layout. Store has its own, in
/// [IconCollapsingHeader], and so does the Marketplace page, where the sky goes on
/// behind the title and the filters.
///
/// The same tabs in the same place on the same near-black, so moving between the
/// three services changes the page and not the top of the screen. Here the open
/// tab is cut from the page under it: these pages start straight away with their
/// own header, and a blue panel between would be an empty band.
///
/// A header from Odoo is worn here as it is on the Store page that was open
/// last, down to the same picture in the same place; only its animation stays
/// behind.
class ServiceBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;

  const ServiceBar({super.key, required this.index, required this.onSelect});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: resolve<StoreHeader>(),
    builder: (context, header, _) =>
        _bar(context, headerLookOf(header, context.colors)),
  );

  Widget _bar(BuildContext context, HeaderLook? look) {
    final colors = context.colors;
    final ground = AppMasthead.behindTabs(colors);
    final topInset = MediaQuery.paddingOf(context).top;
    final dark = look == null || !look.light;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(statusBarColor: AppPalette.transparent),
      child: Stack(
        children: [
          Positioned.fill(
            child: HeaderSky(look: look, ground: ground, topInset: topInset),
          ),
          Padding(
            padding: EdgeInsets.only(
              top: IconCollapsingHeader.tabsTopFor(topInset),
            ),
            child: HeaderColors(
              look: look,
              ground: ground,
              child: IconServiceTabs(
                activeIndex: index,
                onSelect: onSelect,
                page: colors.pageGround,
                // A tab is drawn 46 high and takes a 48 tap.
                child: SizedBox(
                  height: math.max(
                    0,
                    AppSize.minTap - FolderTabs.tabHeightOf(context),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The top of the Store's header, as much of it as shows here. It is laid out at
/// the Store's full height, so the same colour is at the same place on all three.
class HeaderSky extends StatelessWidget {
  final HeaderLook? look;
  final Color ground;
  final double topInset;

  /// Where a page under it wants the sky to go over into its own colour: as high
  /// as this, and gone at the foot. Null leaves it as it is on the Store.
  final ({double height, Color into})? fade;

  const HeaderSky({
    super.key,
    required this.look,
    required this.ground,
    required this.topInset,
    this.fade,
  });

  @override
  Widget build(BuildContext context) {
    final store = IconCollapsingHeader.heightFor(
      topInset: topInset,
      textScale: chromeScale(context),
    );
    final end = store - IconCollapsingHeader.foot;
    final fade = this.fade;
    final height = fade?.height ?? store;
    final look = this.look;
    final picture = HeaderPicture(
      look: look,
      tabsTop: IconCollapsingHeader.tabsTopFor(topInset),
      skyEnd: end,
    );
    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.topCenter,
        minHeight: height,
        maxHeight: height,
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.screen),
          curve: AppMotion.curveMove,
          decoration: BoxDecoration(
            gradient:
                look?.sky(end: end, height: height) ??
                LinearGradient(colors: [ground, ground]),
          ),
          child: fade == null || fade.height <= end
              ? picture
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    picture,
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: fade.height - end,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppMarket.skyFade(fade.into),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
