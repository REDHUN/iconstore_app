import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/design/icon_states.dart';
import '../../../common/widgets/shimmer.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../market/widgets/market_filter_bar.dart' show MarketSheetHandle;
import '../../repair_landing/widgets/repair_search.dart';
import '../post_listing_view_model.dart';
import 'ad_parts.dart';

/// Asks which phone it is. Null when the sheet is closed, and a phone without an
/// id when it is not in the list.
Future<Map<String, dynamic>?> pickAdModel(BuildContext context) =>
    showAppSheet<Map<String, dynamic>>(
      context: context,
      radius: AppNewAd.sheetR,
      handle: const MarketSheetHandle(),
      builder: (_) => const ModelPickerSheet(),
    );

class ModelPickerSheet extends StatelessWidget {
  const ModelPickerSheet({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => ModelPickerViewModel()..load(),
    child: SizedBox(
      // As high with a few phones in it as with many: it does not jump while
      // somebody is typing.
      height: MediaQuery.sizeOf(context).height * AppNewAd.models,
      child: Consumer<ModelPickerViewModel>(
        builder: (context, vm, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: AppNewAd.modelsHead,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SheetHead('Which phone are you selling?'),
                  const SizedBox(height: AppNewAd.modelsSearchTop),
                  RepairSearch(
                    controller: vm.queryController,
                    hint: 'Search model, e.g. Galaxy S23',
                    onChanged: (_) => vm.typed(),
                    onSubmitted: vm.load,
                    onClear: vm.clear,
                  ),
                ],
              ),
            ),
            Expanded(child: _list(context, vm)),
          ],
        ),
      ),
    ),
  );

  Widget _list(BuildContext context, ModelPickerViewModel vm) {
    if (vm.loading) {
      return const ShimmerList(
        count: AppNewAd.modelsWaiting,
        itemHeight: AppNewAd.modelRow,
        padding: AppNewAd.modelsPad,
      );
    }
    if (vm.error case final error?) {
      return SingleChildScrollView(
        child: IconErrorState(error: error, onRetry: vm.load, compact: true),
      );
    }
    final foot = MediaQuery.paddingOf(context).bottom;
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: AppNewAd.modelsPad + EdgeInsets.only(bottom: foot),
      itemCount: vm.models.length + 1,
      itemBuilder: (context, i) {
        if (i == vm.models.length) {
          return _row(
            context,
            name: 'My model isn’t listed',
            line: 'Just describe it in the title',
            model: {'id': null},
          );
        }
        final model = Map<String, dynamic>.from(vm.models[i] as Map);
        return _row(context, name: '${model['display_name']}', model: model);
      },
    );
  }

  Widget _row(
    BuildContext context, {
    required String name,
    String? line,
    required Map<String, dynamic> model,
  }) => AdRow(
    tile: AdTile(
      size: AppNewAd.modelRowTile,
      radius: AppNewAd.modelRowTileR,
      glyph: AppGlyph.phone,
      icon: AppNewAd.modelIcon,
      phone: model['image']?.toString(),
      phonePad: AppNewAd.modelRowPhoto,
    ),
    name: name,
    line: line,
    style: AppNewAd.sheetWords(context.text, AppMarket.ink(context.text)),
    onTap: () => Navigator.pop(context, model),
    height: AppNewAd.modelRow,
    padding: AppNewAd.modelRowPad,
  );
}
