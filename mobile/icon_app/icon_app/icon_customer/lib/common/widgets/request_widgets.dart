import 'package:flutter/material.dart';

import '../../core/design.dart';
import '../../core/format.dart';
import 'animations/animated_empty_state.dart';
import 'animations/animated_entrance.dart';
import 'common.dart';
import 'design/icon_primitives.dart';
import 'design/icon_states.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The record screens: orders, repairs and sell requests.
///
/// These three screens are the same screen with different nouns, so they share
/// one list body. Everything here draws from the design system — the same card,
/// the same type scale, the same skeleton, empty and error states as the store
/// and the marketplace — because a user who buys a phone and then checks the
/// repair they booked should not feel like they changed apps.
/// ─────────────────────────────────────────────────────────────────────────────

/// A full-width status banner at the top of a detail screen.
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
    icon: Icons.check_circle_rounded,
    bg: IconPalette.successSoft,
    fg: IconPalette.success,
  );

  factory RequestBanner.warning(String text, {Key? key}) => RequestBanner(
    key: key,
    text: text,
    icon: Icons.schedule_rounded,
    bg: IconPalette.warningSoft,
    fg: IconPalette.warning,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: IconSpace.md),
      padding: const EdgeInsets.all(IconSpace.lg - 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(IconRadius.md),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg, size: IconSize.iconLg),
          const SizedBox(width: IconSpace.md - 2),
          Expanded(
            child: Text(
              text,
              style: IconType.body.copyWith(
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A `label: value` row inside a detail card.
///
/// The label column is a fixed width so that a stack of these lines up into
/// two readable columns instead of ragging with each label's length.
class DetailInfoRow extends StatelessWidget {
  final String label;
  final String? value;

  const DetailInfoRow(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    if (value == null || value!.isEmpty) return const SizedBox.shrink();
    final d = IconDesign.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: IconSpace.xs + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: IconType.body.copyWith(color: d.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value!,
              style: IconType.body.copyWith(
                fontWeight: FontWeight.w600,
                color: d.textPrimary,
              ),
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
        content: Text(text, style: IconType.body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: IconPalette.error),
            child: const Text('Yes, cancel'),
          ),
        ],
      ),
    ) ??
    false;

/// The progress of an order or a repair, as a vertical list of steps.
///
/// The connector between the ticks is what makes this read as one journey
/// rather than a checklist: it is drawn behind the icons and tinted only as
/// far as the current step, so the remaining distance is visible at a glance.
class StatusTimeline extends StatelessWidget {
  final List<(String, String)> steps;
  final String state;

  const StatusTimeline({super.key, required this.steps, required this.state});

  @override
  Widget build(BuildContext context) {
    if (state == 'cancel') return const SizedBox.shrink();
    final d = IconDesign.of(context);
    final current = steps.indexWhere((s) => s.$1 == state);

    return IconCard(
      bouncy: false,
      padding: const EdgeInsets.all(IconSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < steps.length; i++)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The tick and the line below it, as one column, so the
                // connector always meets the next tick exactly.
                Column(
                  children: [
                    Icon(
                      i <= current
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: i <= current ? d.success : d.border,
                      size: 22,
                    ),
                    if (i < steps.length - 1)
                      Container(
                        width: 2,
                        height: 18,
                        color: i < current ? d.success : d.border,
                      ),
                  ],
                ),
                const SizedBox(width: IconSpace.md - 2),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      steps[i].$2,
                      style: IconType.body.copyWith(
                        fontWeight: i == current
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: i <= current ? d.textPrimary : d.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// One record — an order, a repair, a sell request — as a card.
///
/// The title gets the full width of the card; the status and the amount share
/// the line beneath it. Putting the amount beside the title instead looked
/// tidier at one text size and overflowed at another: a 320dp phone with text
/// scaled to 1.6 leaves about 170dp for that column, which a five-figure
/// rupee amount alone can fill. The two sit in a [Wrap], so when they
/// genuinely cannot share a line the amount drops to its own rather than
/// being truncated — the price is the one thing on this card that must never
/// be shown partially.
class RequestRecordTile extends StatelessWidget {
  final Map<String, dynamic> record;
  final String subtitle;
  final num amount;
  final VoidCallback onTap;

  const RequestRecordTile({
    super.key,
    required this.record,
    required this.subtitle,
    required this.amount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    return IconCard(
      onTap: onTap,
      padding: const EdgeInsets.all(IconSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 58,
            child: IconImagePanel(
              height: 62,
              padding: const EdgeInsets.all(IconSpace.xs + 1),
              child: NetImage(record['image'] as String?, height: 52),
            ),
          ),
          const SizedBox(width: IconSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${record['device'] ?? record['name']}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: IconType.title,
                ),
                if (subtitle.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: IconType.caption.copyWith(color: d.textSecondary),
                  ),
                ],
                const SizedBox(height: IconSpace.sm),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: IconSpace.sm,
                  runSpacing: IconSpace.xs + 2,
                  children: [
                    StatusChip(
                      '${record['state']}',
                      '${record['state_label'] ?? record['state']}',
                    ),
                    Text(
                      inr(amount),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: IconType.price.copyWith(fontSize: 15.5),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: IconSpace.xs),
          Padding(
            padding: const EdgeInsets.only(top: IconSpace.md),
            child: Icon(
              Icons.chevron_right_rounded,
              size: IconSize.icon,
              color: d.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable record list body for the Orders, Sell requests and Repairs screens.
///
/// Carries the design system's three states: a skeleton in the shape of the
/// rows while it fills, an illustrated empty state that says what will appear
/// here, and an error state that tells "you are offline" apart from "we broke".
class RequestRecordListView extends StatelessWidget {
  final bool loading;
  final Object? error;
  final List<dynamic> items;

  /// Which illustration and default copy the empty state uses.
  final EmptyStateKind emptyKind;

  /// The empty state's heading and explanation. Null falls back to the copy
  /// [emptyKind] carries.
  final String? emptyTitle;
  final String? emptyMessage;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;

  final Future<void> Function() onRefresh;
  final String Function(Map<String, dynamic>) subtitleBuilder;
  final num Function(Map<String, dynamic>) amountBuilder;
  final Future<void> Function(Map<String, dynamic>) onTapItem;

  const RequestRecordListView({
    super.key,
    required this.loading,
    required this.error,
    required this.items,
    required this.emptyKind,
    required this.onRefresh,
    required this.subtitleBuilder,
    required this.amountBuilder,
    required this.onTapItem,
    this.emptyTitle,
    this.emptyMessage,
    this.emptyActionLabel,
    this.onEmptyAction,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);

    if (loading && items.isEmpty) {
      return const IconSkeletonLoader(IconSkeleton.list);
    }
    if (error != null && items.isEmpty) {
      return IconErrorState(error: error, onRetry: onRefresh);
    }
    if (items.isEmpty) {
      // Still scrollable, so pulling down can retry on a screen that is empty
      // because the request quietly returned nothing.
      return RefreshIndicator(
        onRefresh: onRefresh,
        color: d.primary,
        backgroundColor: d.card,
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: IconEmptyState(
                kind: emptyKind,
                title: emptyTitle,
                message: emptyMessage,
                actionLabel: emptyActionLabel,
                onAction: onEmptyAction,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: d.primary,
      backgroundColor: d.card,
      child: ListView.separated(
        padding: IconSpace.listPad,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: IconSpace.md),
        itemBuilder: (_, i) {
          final r = Map<String, dynamic>.from(items[i] as Map);
          return AnimatedEntrance(
            index: i,
            playKey: '${items.length}',
            child: RequestRecordTile(
              record: r,
              subtitle: subtitleBuilder(r),
              amount: amountBuilder(r),
              onTap: () => onTapItem(r),
            ),
          );
        },
      ),
    );
  }
}
