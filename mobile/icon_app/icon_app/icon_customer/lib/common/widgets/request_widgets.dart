import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import 'common.dart';
import 'shimmer.dart';

class RequestBanner extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color bg;
  final Color fg;

  const RequestBanner({
    super.key,
    required this.text,
    required this.icon,
    required this.bg,
    required this.fg,
  });

  factory RequestBanner.success(String text, {Key? key}) => RequestBanner(
    key: key,
    text: text,
    icon: Icons.check_circle,
    bg: IconPalette.successSoft,
    fg: IconPalette.success,
  );

  factory RequestBanner.warning(String text, {Key? key}) => RequestBanner(
    key: key,
    text: text,
    icon: Icons.schedule,
    bg: IconPalette.warningSoft,
    fg: IconPalette.warning,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: fg, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class DetailInfoRow extends StatelessWidget {
  final String label;
  final String? value;

  const DetailInfoRow(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    if (value == null || value!.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(color: IconColors.muted)),
          ),
          Expanded(
            child: Text(
              value!,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

String formatRequestAddress(Map? address) {
  if (address == null) return '';
  return [
    address['street'],
    address['street2'],
    address['city'],
    address['zip'],
  ].where((v) => v != null && '$v'.isNotEmpty).join(', ');
}

Future<bool> confirmCancelRequest(BuildContext context, String text) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Yes, cancel'),
          ),
        ],
      ),
    ) ??
    false;

class StatusTimeline extends StatelessWidget {
  final List<(String, String)> steps;
  final String state;

  const StatusTimeline({super.key, required this.steps, required this.state});

  @override
  Widget build(BuildContext context) {
    if (state == 'cancel') return const SizedBox.shrink();
    final current = steps.indexWhere((s) => s.$1 == state);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            for (var i = 0; i < steps.length; i++)
              Row(
                children: [
                  Icon(
                    i <= current
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: i <= current
                        ? IconColors.success
                        : IconColors.border,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      steps[i].$2,
                      style: TextStyle(
                        fontWeight: i == current
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: i <= current ? IconColors.ink : IconColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Reusable record list body for Orders, Sell requests and Repairs screens.
class RequestRecordListView extends StatelessWidget {
  final bool loading;
  final Object? error;
  final List<dynamic> items;
  final String emptyMessage;
  final Future<void> Function() onRefresh;
  final String Function(Map<String, dynamic>) subtitleBuilder;
  final num Function(Map<String, dynamic>) amountBuilder;
  final Future<void> Function(Map<String, dynamic>) onTapItem;

  const RequestRecordListView({
    super.key,
    required this.loading,
    required this.error,
    required this.items,
    required this.emptyMessage,
    required this.onRefresh,
    required this.subtitleBuilder,
    required this.amountBuilder,
    required this.onTapItem,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) return const ShimmerList();
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$error', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onRefresh,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }
    if (items.isEmpty) return Center(child: Text(emptyMessage));
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final r = Map<String, dynamic>.from(items[i] as Map);
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(10),
              leading: SizedBox(
                width: 50,
                child: NetImage(r['image'] as String?, height: 50),
              ),
              title: Text(
                '${r['device'] ?? r['name']}',
                maxLines: 2,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    StatusChip(
                      '${r['state']}',
                      '${r['state_label'] ?? r['state']}',
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        subtitleBuilder(r),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              trailing: Text(
                inr(amountBuilder(r)),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              onTap: () => onTapItem(r),
            ),
          );
        },
      ),
    );
  }
}
