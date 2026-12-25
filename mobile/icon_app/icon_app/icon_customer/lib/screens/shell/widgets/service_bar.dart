import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../common/widgets/design/icon_navigation.dart';
import '../../../theme/theme.dart';

/// Fixed top service bar shown above Marketplace and Repair (Store embeds its
/// own, in [IconCollapsingHeader]).
///
/// It takes the same masthead ground as the Store's header, so moving between
/// the three services does not change the colour of the top of the screen.
/// Under a palette whose chrome is white this is a white bar with a hairline,
/// exactly as before.
class ServiceBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;

  const ServiceBar({super.key, required this.index, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = colors.headerGround != colors.surface;

    // The switcher is hidden for now (see [kShowServiceSwitcher]). The bar
    // still paints the status-bar ground so the top of Market and Repair keeps
    // its colour; only the segmented control and its padding go away.
    if (!kShowServiceSwitcher) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: dark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: AppPalette.transparent,
              )
            : SystemUiOverlayStyle.dark,
        child: Container(
          height: MediaQuery.of(context).padding.top,
          decoration: BoxDecoration(color: colors.headerGround),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark
          ? SystemUiOverlayStyle.light.copyWith(
              statusBarColor: AppPalette.transparent,
            )
          : SystemUiOverlayStyle.dark,
      child: Container(
        decoration: BoxDecoration(
          color: colors.headerGround,
          borderRadius: dark
              ? const BorderRadius.vertical(
                  bottom: Radius.circular(AppRadius.hero),
                )
              : null,
          border: dark
              ? null
              : Border(bottom: BorderSide(color: colors.border)),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          MediaQuery.of(context).padding.top + AppSpacing.s8,
          AppSpacing.page,
          AppSpacing.s12,
        ),
        child: InverseColors(
          child: IconServiceSwitcher(activeIndex: index, onSelect: onSelect),
        ),
      ),
    );
  }
}
