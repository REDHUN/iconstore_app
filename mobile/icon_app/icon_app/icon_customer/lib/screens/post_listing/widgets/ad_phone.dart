import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../sell_booking/widgets/sell_field.dart';
import '../post_listing_view_model.dart';
import 'ad_parts.dart';

/// The model of the phone, its size, and the title of the ad.
class AdPhone extends StatelessWidget {
  final PostListingViewModel vm;
  final VoidCallback onModel;

  /// Where the page finds the title, when something is missing in it.
  final Key titleKey;

  const AdPhone({
    super.key,
    required this.vm,
    required this.onModel,
    required this.titleKey,
  });

  @override
  Widget build(BuildContext context) {
    final model = vm.model;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdCard(
          tile: AdTile(
            size: AppNewAd.modelTile,
            radius: AppNewAd.modelTileR,
            glyph: AppGlyph.phone,
            icon: AppNewAd.modelIcon,
            phone: model?['image']?.toString(),
            phonePad: AppNewAd.modelPhoto,
          ),
          name: model == null
              ? 'Choose model (optional)'
              : '${model['display_name']}',
          line: model == null ? 'Helps buyers find your ad' : 'Tap to change',
          onTap: onModel,
          height: AppNewAd.model,
          padding: AppNewAd.rowPad,
        ),
        const SizedBox(height: AppNewAd.sizesTop),
        _sizesHead(context),
        if (vm.otherSize)
          SellField(
            label: 'RAM / storage',
            hint: '8 / 128 GB',
            controller: vm.storageController,
            action: TextInputAction.done,
          )
        else
          AdPicks(
            choices: PostListingViewModel.storages,
            chosen: vm.storageController.text,
            onPick: vm.selectStorage,
          ),
        const SizedBox(height: AppNewAd.sizesFoot),
        SellField(
          key: titleKey,
          label: 'Ad title *',
          hint: 'e.g. iPhone 13, 128 GB, blue',
          controller: vm.titleController,
          capitals: TextCapitalization.sentences,
          // Of several lines, and still without a key for a new one.
          keyboard: TextInputType.text,
          action: TextInputAction.done,
          lines: AppNewAd.titleLines,
          formatters: [
            FilteringTextInputFormatter.singleLineFormatter,
            LengthLimitingTextInputFormatter(PostListingViewModel.titleLength),
          ],
          onChanged: (_) => vm.onTitleManuallyEdited(),
          wrong: vm.wrong(AdPart.title),
        ),
      ],
    );
  }

  Widget _sizesHead(BuildContext context) {
    final other = vm.otherSize ? 'Choose from the list' : 'Other size';
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppNewAd.sizesRow),
      // The button goes under the words where they do not fit side by side.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppNewAd.gap,
        children: [
          Semantics(
            header: true,
            child: Text(
              'RAM / storage',
              style: AppNewAd.sizesName(context.text),
            ),
          ),
          AppPressable(
            onTap: vm.toggleOtherSize,
            semanticLabel: other,
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                other,
                style: AppNewAd.sizesOther(
                  context.text,
                  AppRepair.change(context.colors),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
