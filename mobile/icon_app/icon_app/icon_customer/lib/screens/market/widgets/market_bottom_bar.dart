import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/common.dart';
import '../../../state/market_state.dart';
import '../../../theme/theme.dart';

/// 5-slot marketplace bottom navigation bar with central lime Sell CTA button.
class MarketBottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onSell;

  const MarketBottomBar({
    super.key,
    required this.index,
    required this.onSelect,
    required this.onSell,
  });

  @override
  Widget build(BuildContext context) {
    final unread = context.select<MarketState, int>((m) => m.unread);
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.borderHairline)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      child: SizedBox(
        height: 62,
        child: Row(
          children: [
            _tab(context, 0, Icons.search_rounded, 'Browse'),
            _tab(
              context,
              1,
              Icons.chat_bubble_outline_rounded,
              'Chats',
              badge: unread,
            ),
            Expanded(
              child: Center(
                child: Tooltip(
                  message: 'Post an ad',
                  child: Material(
                    color: context.colors.accent,
                    shape: const CircleBorder(),
                    elevation: 2,
                    shadowColor: context.colors.actionPrimary.withValues(
                      alpha: 0.35,
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        AppHaptics.light();
                        onSell();
                      },
                      child: SizedBox(
                        width: 52,
                        height: 52,
                        child: Icon(
                          Icons.add_rounded,
                          size: 28,
                          color: context.colors.mainOn(context.colors.accent),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _tab(context, 2, Icons.receipt_long_outlined, 'My ads'),
            _tab(context, 3, Icons.favorite_border_rounded, 'Saved'),
          ],
        ),
      ),
    );
  }

  Widget _tab(
    BuildContext context,
    int i,
    IconData icon,
    String label, {
    int badge = 0,
  }) {
    final selected = index == i;
    final color = selected
        ? context.colors.mainInk
        : context.colors.textSecondary;
    return Expanded(
      child: Material(
        color: AppPalette.transparent,
        child: InkWell(
          onTap: () => onSelect(i),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: 22, color: color),
                  if (badge > 0)
                    Positioned(
                      top: -4,
                      right: -8,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 16),
                        height: 16,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: context.colors.actionPrimary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badge > 9 ? '9+' : '$badge',
                          style: TextStyle(
                            color: context.colors.markOn(
                              context.colors.actionPrimary,
                            ),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
