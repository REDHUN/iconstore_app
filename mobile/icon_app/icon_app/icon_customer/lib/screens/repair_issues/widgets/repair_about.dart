import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_feedback.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../repair_landing/widgets/repair_issue_grid.dart';

/// One line of a price list: a service with a price for this phone, or a service
/// alone. Everything in it comes from the server, and any of it may be missing.
class RepairLine {
  final Map<String, dynamic> item;
  final Map<String, dynamic> issue;

  RepairLine(this.item)
    : issue = Map<String, dynamic>.from((item['issue'] as Map?) ?? item);

  String get name => '${issue['name'] ?? ''}';
  String get about => _word(issue['description']);
  num get price => _number(item['price']);

  /// The old price, when it was higher.
  num get was {
    final was = _number(item['compare_price']);
    return price > 0 && was > price ? was : 0;
  }

  int get percentOff => was > 0 ? ((was - price) / was * 100).round() : 0;

  int get _months =>
      _number(item['warranty_months'] ?? issue['warranty_months']).toInt();
  String get warranty => _months > 0 ? '$_months-month warranty' : '';
  String get quality => _word(item['part_quality']);
  String get duration => _word(item['duration'] ?? issue['duration']);

  /// The warranty, and which part is used.
  String get promise =>
      [warranty, quality].where((word) => word.isNotEmpty).join(' · ');
  String get meta => [
    quality,
    warranty,
    duration,
  ].where((word) => word.isNotEmpty).join(' · ');

  static String _word(Object? value) =>
      value == null || value == false ? '' : '$value'.trim();
  static num _number(Object? value) => value is num ? value : 0;
}

/// The small i after a name. It stands over the card and is not a part of it: it
/// opens the sheet and does not add the service.
class RepairInfoButton extends StatelessWidget {
  final RepairLine line;

  const RepairInfoButton(this.line, {super.key});

  /// Where it stands for its drawing to begin [x] from the left, with its middle
  /// at [middle].
  static Widget at(
    RepairLine line, {
    required double x,
    required double middle,
  }) => Positioned(
    left: x - (AppRepair.infoTap - AppRepair.info) / 2,
    top: middle - AppRepair.infoTap / 2,
    child: RepairInfoButton(line),
  );

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: () => showRepairAbout(context, line),
    semanticLabel: 'About ${line.name}',
    enforceMinTap: false,
    child: SizedBox.square(
      dimension: AppRepair.infoTap,
      child: Center(
        child: AppIcon(
          AppGlyph.info,
          size: AppRepair.info,
          color: AppRepair.small(context.text).color,
        ),
      ),
    ),
  );
}

/// What a service is, how long it takes and how long it is guaranteed.
Future<void> showRepairAbout(
  BuildContext context,
  RepairLine line,
) => showAppSheet<void>(
  context: context,
  radius: AppMarket.sheetR,
  builder: (sheet) => SingleChildScrollView(
    padding: AppRepair.aboutPad.copyWith(
      bottom:
          AppRepair.aboutPad.bottom + MediaQuery.viewPaddingOf(sheet).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            RepairIssueTile(issue: line.issue),
            const SizedBox(width: AppRepair.aboutGap),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(line.name, style: AppRepair.section(sheet.text)),
              ),
            ),
          ],
        ),
        if (line.about.isNotEmpty) ...[
          const SizedBox(height: AppRepair.aboutTextTop),
          Text(line.about, style: AppRepair.aboutText(sheet.text)),
        ],
        if (line.meta.isNotEmpty) ...[
          const SizedBox(height: AppRepair.aboutMetaTop),
          Text(line.meta, style: AppRepair.aboutMeta(sheet.text)),
        ],
        const SizedBox(height: AppRepair.aboutButtonTop),
        AppPressable(
          onTap: () => Navigator.pop(sheet),
          semanticLabel: 'Close',
          child: Container(
            constraints: BoxConstraints(minHeight: AppRepair.barButton.height),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: sheet.market.mapCardView,
              borderRadius: AppRepair.barButtonR,
            ),
            child: Text('Close', style: AppRepair.pricedName(sheet.text)),
          ),
        ),
      ],
    ),
  ),
);
