import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/legacy_colors.dart';

/// Bottom action bar for prospective buyers (Call, optional WhatsApp, Chat with seller).
class ListingBuyerBar extends StatelessWidget {
  final bool allowWhatsApp;
  final VoidCallback onCall;
  final VoidCallback onWhatsApp;
  final VoidCallback onChat;

  const ListingBuyerBar({
    super.key,
    required this.allowWhatsApp,
    required this.onCall,
    required this.onWhatsApp,
    required this.onChat,
  });

  Widget _squareAction(IconData icon, String tooltip, VoidCallback onTap) =>
      Tooltip(
        message: tooltip,
        child: Material(
          color: LegacyColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: LegacyColors.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: SizedBox(
              width: 54,
              height: 54,
              child: Icon(icon, size: 20, color: LegacyColors.primary),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return BottomAction(
      child: Row(
        children: [
          _squareAction(Icons.call_outlined, 'Call the seller', onCall),
          if (allowWhatsApp) ...[
            const SizedBox(width: 8),
            _squareAction(Icons.chat_outlined, 'WhatsApp', onWhatsApp),
          ],
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                backgroundColor: LegacyColors.primary,
                foregroundColor: LegacyColors.white,
              ),
              onPressed: onChat,
              icon: const Icon(Icons.forum_outlined, size: 20),
              label: const Text('Chat with seller'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom action bar for the listing owner (Remove, Edit, Mark sold / Relist).
class ListingOwnerBar extends StatelessWidget {
  final String state;
  final bool busy;
  final VoidCallback onRemove;
  final VoidCallback onEdit;
  final VoidCallback onToggleSold;

  const ListingOwnerBar({
    super.key,
    required this.state,
    required this.busy,
    required this.onRemove,
    required this.onEdit,
    required this.onToggleSold,
  });

  @override
  Widget build(BuildContext context) {
    if (state == 'hidden') return const SizedBox.shrink();
    return BottomAction(
      child: Row(
        children: [
          IconButton(
            tooltip: 'Remove ad',
            onPressed: busy ? null : onRemove,
            icon: const Icon(Icons.delete_outline, color: LegacyColors.error),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
              ),
              onPressed: busy ? null : onEdit,
              child: const Text('Edit'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: FilledButton(
              onPressed: busy ? null : onToggleSold,
              child: Text(state == 'sold' ? 'Relist ad' : 'Mark as sold'),
            ),
          ),
        ],
      ),
    );
  }
}
