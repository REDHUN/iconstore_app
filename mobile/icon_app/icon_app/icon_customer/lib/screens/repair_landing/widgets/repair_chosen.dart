import 'package:flutter/material.dart';

import '../../../common/widgets/brand_logo.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/fit_labels.dart';
import 'repair_card.dart';
import 'repair_issue_visual.dart';

/// What has been chosen on the way here, with "Change".

/// The service, over the full width.
class RepairChosenService extends StatelessWidget {
  final Map<String, dynamic> issue;
  final String name;
  final VoidCallback onChange;

  const RepairChosenService({
    super.key,
    required this.issue,
    required this.name,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onChange,
    semanticLabel: 'Change service: $name',
    child: RepairCard(
      radius: AppRepair.flowCardR,
      padding: AppRepair.chosenPad,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: AppRepair.chosenRow - AppRepair.chosenPad.vertical,
        ),
        child: Row(
          children: [
            _tile(context, _service(context, issue)),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: 'Service: ',
                  children: [
                    TextSpan(
                      text: name,
                      style: AppRepair.chosenName(context.text),
                    ),
                  ],
                ),
                style: AppRepair.chosenWords(context.text),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Text(
              'Change',
              style: AppRepair.changeWords(
                context.text,
                AppRepair.change(context.colors),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The service and the brand side by side, or the brand alone when no service has
/// been chosen.
class RepairChosen extends StatelessWidget {
  /// Null when there is none.
  final ({Map<String, dynamic> issue, String name, VoidCallback onChange})?
  service;
  final Map<String, dynamic> brand;
  final VoidCallback onChangeBrand;

  const RepairChosen({
    super.key,
    required this.service,
    required this.brand,
    required this.onChangeBrand,
  });

  @override
  Widget build(BuildContext context) {
    final brandHalf = _half(
      context,
      what: 'brand',
      name: '${brand['name']}',
      picture: BrandLogo(
        brand,
        area: AppRepair.chosenLogo,
        most: AppRepair.chosenLogoMost,
        on: AppRepair.tile(context.colors),
      ),
      onTap: onChangeBrand,
    );
    if (service case final service?) {
      final serviceHalf = _half(
        context,
        what: 'service',
        name: service.name,
        picture: _service(context, service.issue),
        onTap: service.onChange,
      );
      return RepairCard(
        radius: AppRepair.flowCardR,
        child: LayoutBuilder(
          builder: (context, box) => _fits(context, box.maxWidth / 2)
              ? Row(
                  children: [
                    Expanded(child: serviceHalf),
                    SizedBox(
                      width: AppSize.hairline,
                      height: AppRepair.chosenRule,
                      child: ColoredBox(color: context.market.fieldRule),
                    ),
                    Expanded(child: brandHalf),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    serviceHalf,
                    SizedBox(
                      height: AppSize.hairline,
                      child: ColoredBox(color: context.market.rule),
                    ),
                    brandHalf,
                  ],
                ),
        ),
      );
    }
    return RepairCard(radius: AppRepair.flowCardR, child: brandHalf);
  }

  /// Whether no word would be broken in halves of [width]. If one would, they
  /// stand one under the other.
  bool _fits(BuildContext context, double width) {
    final room =
        width -
        AppRepair.chosenHalfPad.horizontal -
        AppRepair.chosenTile -
        AppSpacing.s12 -
        AppSize.hairline;
    final style = AppRepair.chosenName(context.text);
    final scaler = MediaQuery.textScalerOf(context);
    return 'Change ${service?.name} ${brand['name']}'
        .split(' ')
        .every((word) => labelWidth(context, word, style, scaler) <= room);
  }

  Widget _half(
    BuildContext context, {
    required String what,
    required String name,
    required Widget picture,
    required VoidCallback onTap,
  }) => AppPressable(
    onTap: onTap,
    semanticLabel: 'Change $what: $name',
    child: Padding(
      padding: AppRepair.chosenHalfPad,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: AppRepair.chosenRow - AppRepair.chosenHalfPad.vertical,
        ),
        child: Row(
          children: [
            _tile(context, picture),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(name, style: AppRepair.chosenName(context.text)),
                  Text(
                    'Change',
                    style: AppRepair.changeSmall(
                      context.text,
                      AppRepair.change(context.colors),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _service(BuildContext context, Map<String, dynamic> issue) =>
    RepairIssueVisual(
      issue: issue,
      size: AppRepair.chosenPicture,
      iconSize: AppRepair.chosenIcon,
      iconColor: context.market.mark,
    );

Widget _tile(BuildContext context, Widget picture) => Container(
  width: AppRepair.chosenTile,
  height: AppRepair.chosenTile,
  alignment: Alignment.center,
  decoration: BoxDecoration(
    color: AppRepair.tile(context.colors),
    borderRadius: AppRepair.chosenTileR,
  ),
  child: picture,
);

/// One of a few to choose from: a series, or a service on the sheet.
class RepairPill extends StatelessWidget {
  final String label;
  final bool chosen;
  final VoidCallback onTap;

  const RepairPill({
    super.key,
    required this.label,
    required this.chosen,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    selected: chosen,
    child: AppPressable(
      onTap: onTap,
      semanticLabel: label,
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.press),
          constraints: const BoxConstraints(minHeight: AppRepair.pill),
          padding: AppRepair.pillPad,
          decoration: BoxDecoration(
            color: chosen ? context.market.fill : context.colors.surface,
            borderRadius: AppRadius.chipR,
            boxShadow: context.market.chipShadow,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: AppRepair.pillWords(
                context.text,
                chosen ? context.market.onFill : AppMarket.ink(context.text),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
