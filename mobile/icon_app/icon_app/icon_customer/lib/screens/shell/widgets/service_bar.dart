import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_navigation.dart';
import '../../../core/theme.dart';

/// Fixed top service bar shown above Marketplace and Repair (Store embeds its own).
class ServiceBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;

  const ServiceBar({super.key, required this.index, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.fromLTRB(
        IconSpace.screen,
        MediaQuery.of(context).padding.top + IconSpace.sm,
        IconSpace.screen,
        IconSpace.md,
      ),
      child: IconServiceSwitcher(activeIndex: index, onSelect: onSelect),
    );
  }
}
