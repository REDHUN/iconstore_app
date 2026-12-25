import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/legacy_colors.dart';

/// Modal bottom sheet letting the user pick a product catalogue sort order.
Future<String?> showSortBottomSheet(
  BuildContext context, {
  required Map<String, String> options,
  required String current,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: LegacyColors.white,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Sort by',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            for (final entry in options.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SelectTile(
                  title: entry.value,
                  selected: current == entry.key,
                  trailing: current == entry.key
                      ? const Icon(Icons.check, size: 20)
                      : null,
                  onTap: () => Navigator.pop(c, entry.key),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
