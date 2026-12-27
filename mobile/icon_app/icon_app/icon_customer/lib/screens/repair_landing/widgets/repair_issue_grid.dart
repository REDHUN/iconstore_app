import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/shimmer.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_feedback.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/fit_labels.dart';
import 'repair_card.dart';
import 'repair_issue_visual.dart';
import 'repair_step_progress.dart';

/// The first services, and "View more" for a sheet with all of them.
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

  Future<void> _openAll(BuildContext context) async {
    AppHaptics.tap();
    final picked = await showAppSheet<int>(
      context: context,
      expand: true,
      radius: AppMarket.sheetR,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.s8,
              AppSpacing.s8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Services Available',
                      style: AppRepair.section(sheet.text),
                    ),
                  ),
                ),
                AppPressable(
                  onTap: () => Navigator.pop(sheet),
                  semanticLabel: 'Close',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s12,
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text('Close', style: AppRepair.more(sheet.text)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: AppRepair.sheetGridPad.copyWith(
                bottom: AppSpacing.s24 + MediaQuery.viewPaddingOf(sheet).bottom,
              ),
              child: _Services(
                issues: issues,
                onTap: (id) => Navigator.pop(sheet, id),
              ),
            ),
          ),
        ],
      ),
    );
    if (picked != null) onTapIssue(picked);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: AppRepair.gridPad,
        child: _Services(issues: null),
      );
    }
    if (error != null) {
      return RepairLoadError(
        message: 'Could not load repair types.',
        onRetry: onRetry,
      );
    }
    if (issues.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.s20),
        child: Text(
          'No repair types available yet.',
          style: AppRepair.hint(context.text),
        ),
      );
    }
    final more = issues.length > AppRepair.first;
    return Column(
      children: [
        Padding(
          padding: AppRepair.gridPad,
          child: _Services(
            issues: more ? issues.sublist(0, AppRepair.first) : issues,
            onTap: onTapIssue,
          ),
        ),
        if (more) ...[
          const SizedBox(height: AppRepair.moreTop),
          RepairMore(what: 'services', onTap: () => _openAll(context)),
        ] else
          const SizedBox(height: AppRepair.moreFoot),
      ],
    );
  }
}

/// Services side by side, or the places where they will be while [issues] is
/// null.
class _Services extends StatelessWidget {
  final List<dynamic>? issues;
  final ValueChanged<int>? onTap;

  const _Services({required this.issues, this.onTap});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final style = AppRepair.service(context.text);
      final scaler = MediaQuery.textScalerOf(context);
      final columns = AppRepair.columns(
        box.maxWidth,
        scaler.scale(style.fontSize!) / style.fontSize!,
      );
      final shown = [
        for (final issue in issues ?? const [])
          Map<String, dynamic>.from(issue as Map),
      ];
      final tile = AppRepair.tileSizeIn(box.maxWidth / columns);
      final names = [
        for (final issue in shown)
          RepairIssueVisual.shortLabel('${issue['name']}'),
      ];
      final words = fitLines(
        context,
        labels: names,
        style: style,
        room: box.maxWidth / columns - AppRepair.nameSide * 2,
        lines: AppRepair.nameLines,
      );
      final nameHeight = (AppMarket.line(style, words) * AppRepair.nameLines)
          .ceilToDouble();

      return RepairGrid(
        count: issues == null ? AppRepair.first : shown.length,
        columns: columns,
        lineGap: AppRepair.rowGap,
        builder: (context, i) {
          if (issues == null) {
            return _Waiting(tile: tile, nameHeight: nameHeight);
          }
          final issue = shown[i];
          return AppPressable(
            onTap: () {
              AppHaptics.tap();
              onTap?.call(issue['id'] as int);
            },
            semanticLabel: '${issue['name']}',
            child: Column(
              children: [
                RepairIssueTile(issue: issue, size: tile),
                const SizedBox(height: AppRepair.nameTop),
                Container(
                  height: nameHeight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppRepair.nameSide,
                  ),
                  alignment: Alignment.topCenter,
                  child: Text(
                    names[i],
                    textAlign: TextAlign.center,
                    maxLines: AppRepair.nameLines,
                    overflow: TextOverflow.ellipsis,
                    textScaler: words,
                    style: style,
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

class _Waiting extends StatelessWidget {
  final double tile;
  final double nameHeight;

  const _Waiting({required this.tile, required this.nameHeight});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Shimmer(
        child: ShimmerBox(width: tile, height: tile, radius: AppRepair.tileR),
      ),
      SizedBox(height: AppRepair.nameTop + nameHeight),
    ],
  );
}

/// The picture of a service on its pale tile.
class RepairIssueTile extends StatelessWidget {
  final Map<String, dynamic> issue;
  final double size;

  const RepairIssueTile({
    super.key,
    required this.issue,
    this.size = AppRepair.tileSize,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppRepair.tile(context.colors),
      borderRadius: AppRepair.tileR,
    ),
    child: RepairIssueVisual(
      issue: issue,
      size: AppRepair.picture * size / AppRepair.tileSize,
      iconSize: AppRepair.icon,
      iconColor: context.market.mark,
    ),
  );
}

/// The way to say in words what is wrong, and then what was said.
class RepairDescribeButton extends StatelessWidget {
  final String note;
  final VoidCallback onTap;

  const RepairDescribeButton({
    super.key,
    required this.note,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final words = note.isEmpty ? 'Something else? Describe it' : 'Note: $note';
    return AppPressable(
      onTap: onTap,
      semanticLabel: words,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppRepair.describeRow),
        child: Padding(
          padding: AppRepair.describePad,
          child: Row(
            children: [
              AppIcon(
                AppGlyph.pencil,
                size: AppRepair.describeIcon,
                color: context.market.orange,
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Text(
                  words,
                  // The invitation is always whole; a long note is not.
                  maxLines: note.isEmpty ? null : 1,
                  overflow: note.isEmpty ? null : TextOverflow.ellipsis,
                  style: AppRepair.describe(context.text),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              AppIcon(
                AppGlyph.chevronRight,
                size: AppRepair.moreIcon,
                color: context.market.quiet,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<String?> showRepairNoteSheet(
  BuildContext context, {
  required String initialNote,
}) {
  final c = TextEditingController(text: initialNote);
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: context.colors.surface,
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
          Text(
            'Optional. Helps the technician bring the right parts.',
            style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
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
