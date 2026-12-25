import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../common/widgets/design/icon_navigation.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// The Store / Marketplace / Repair tabs above Marketplace and Repair (Store
/// has its own, in [IconCollapsingHeader]).
///
/// The same tabs in the same place on the same navy, so moving between the
/// three services changes the page and not the top of the screen. Here the open
/// tab is cut from the page under it: these two pages start straight away with
/// their own header, and a glass panel between would be an empty band.
class ServiceBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;

  const ServiceBar({super.key, required this.index, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ground = colors.surfaceInverse;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: AppPalette.transparent,
      ),
      child: ColoredBox(
        color: ground,
        child: Padding(
          padding: EdgeInsets.only(
            top: MediaQuery.paddingOf(context).top + AppSpacing.s4,
          ),
          child: InverseColors(
            ground: ground,
            child: IconServiceTabs(
              activeIndex: index,
              onSelect: onSelect,
              page: colors.surface,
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
      ),
    );
  }
}
