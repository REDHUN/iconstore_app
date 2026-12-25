import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/shimmer.dart';
import '../../../core/colors/legacy_colors.dart';
import 'repair_issue_visual.dart';
import 'repair_step_progress.dart';

/// Horizontal scrollable repair service strip + "View More >" modal picker + note trigger.
class RepairIssueGrid extends StatelessWidget {
  final bool loading;
  final Object? error;
  final List<dynamic> issues;
  final ValueChanged<int> onTapIssue;
  final VoidCallback onRetry;

  const RepairIssueGrid({
    super.key,
    required this.loading,
    required this.error,
    required this.issues,
    required this.onTapIssue,
    required this.onRetry,
  });

  Future<void> _openAllIssuesSheet(BuildContext context) async {
    AppHaptics.tap();
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: LegacyColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, ctrl) => Column(
          children: [
            const SizedBox(height: 12),
            const RepairSheetHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Services Available',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: LegacyColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: LegacyColors.divider),
            Expanded(
              child: GridView.builder(
                controller: ctrl,
                padding: const EdgeInsets.all(16),
                itemCount: issues.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.86,
                ),
                itemBuilder: (_, i) {
                  final item = Map<String, dynamic>.from(issues[i] as Map);
                  return _issueTile(
                    item,
                    () => Navigator.pop(ctx, item['id'] as int),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null) onTapIssue(picked);
  }

  Widget _issueTile(Map<String, dynamic> issue, VoidCallback onTap) {
    final name = '${issue['name']}';
    return Semantics(
      button: true,
      label: name,
      child: Material(
        color: LegacyColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: LegacyColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            AppHaptics.tap();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: LegacyColors.imageBackground,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Center(
                    child: RepairIssueVisual(
                      issue: issue,
                      size: 40,
                      iconSize: 22,
                      iconColor: LegacyColors.primary,
                      radius: 9,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: Center(
                    child: Text(
                      RepairIssueVisual.shortLabel(name),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        color: LegacyColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return SizedBox(
        height: 112,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: 5,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (_, _) => const SizedBox(
            width: 96,
            child: Shimmer(
              child: ShimmerBox(radius: BorderRadius.all(Radius.circular(16))),
            ),
          ),
        ),
      );
    }
    if (error != null) {
      return Container(
        decoration: BoxDecoration(
          color: LegacyColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: LegacyColors.border),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'Could not load repair types.',
              textAlign: TextAlign.center,
              style: TextStyle(color: LegacyColors.textSecondary),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      );
    }
    if (issues.isEmpty) {
      return const Text(
        'No repair types available yet.',
        style: TextStyle(color: LegacyColors.textSecondary),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 116,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: issues.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final issue = Map<String, dynamic>.from(issues[i] as Map);
              return SizedBox(
                width: 98,
                child: _issueTile(issue, () => onTapIssue(issue['id'] as int)),
              );
            },
          ),
        ),
        if (issues.length > 3) ...[
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: () => _openAllIssuesSheet(context),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.chevron_right_rounded, size: 18),
              label: const Text(
                'View more',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              style: TextButton.styleFrom(
                foregroundColor: LegacyColors.primary,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class RepairDescribeButton extends StatelessWidget {
  final String note;
  final VoidCallback onTap;

  const RepairDescribeButton({
    super.key,
    required this.note,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Material(
      color: LegacyColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: LegacyColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.edit_note_outlined,
                size: 18,
                color: LegacyColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  note.isEmpty ? 'Something else? Describe it' : 'Note: $note',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: note.isEmpty
                        ? LegacyColors.textSecondary
                        : LegacyColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<String?> showRepairNoteSheet(
  BuildContext context, {
  required String initialNote,
}) {
  final c = TextEditingController(text: initialNote);
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: LegacyColors.background,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.of(ctx).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const RepairSheetHandle(),
          const SizedBox(height: 18),
          const Text(
            'What happened to the phone?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Optional. Helps the technician bring the right parts.',
            style: TextStyle(fontSize: 13, color: LegacyColors.textSecondary),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: c,
            maxLines: 3,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'e.g. Dropped in water, screen flickers on and off',
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Save note'),
          ),
        ],
      ),
    ),
  );
}
