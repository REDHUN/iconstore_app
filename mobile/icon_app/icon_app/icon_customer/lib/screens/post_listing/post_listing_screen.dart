import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_success_view.dart';
import '../../common/widgets/common.dart' show showMessage;
import '../../core/format.dart';
import '../../state/auth_state.dart';
import '../../theme/theme.dart';
import '../../ui/components/components.dart';
import '../location_picker/location_picker_screen.dart';
import '../login/login_input.dart' show MobileNumberFormatter;
import '../login/login_screen.dart';
import '../market/widgets/market_filter_bar.dart' show MarketSheetHandle;
import '../repair_landing/widgets/repair_step_page.dart';
import '../sell_booking/widgets/sell_field.dart';
import '../sell_start/widgets/sell_bar.dart';
import '../sell_start/widgets/sell_brand_page.dart' show SellHeading;
import 'post_listing_view_model.dart';
import 'widgets/ad_condition.dart';
import 'widgets/ad_contact.dart';
import 'widgets/ad_parts.dart';
import 'widgets/ad_phone.dart';
import 'widgets/ad_photos.dart';
import 'widgets/model_picker_sheet.dart';

/// Opens the post-an-ad form (asks to log in first). Returns true when an ad was saved.
Future<bool> openPostListing(
  BuildContext context, {
  Map<String, dynamic>? listing,
}) async {
  if (!await ensureLoggedIn(context) || !context.mounted) return false;
  final saved = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => PostListingScreen(listing: listing),
      fullscreenDialog: listing == null,
    ),
  );
  return saved == true;
}

class PostListingScreen extends StatelessWidget {
  final Map<String, dynamic>? listing;

  const PostListingScreen({super.key, this.listing});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => PostListingViewModel(
        authState: c.read<AuthState>(),
        existingListing: listing,
      ),
      child: const _PostListingView(),
    );
  }
}

class _PostListingView extends StatefulWidget {
  const _PostListingView();

  @override
  State<_PostListingView> createState() => _PostListingViewState();
}

class _PostListingViewState extends State<_PostListingView> {
  static const _names = ['Photos and phone', 'Condition', 'Price and contact'];

  /// Each part that can have something missing. Only those of the open step are
  /// on the page.
  final _parts = {for (final part in AdPart.values) part: GlobalKey()};

  void _say(String words) => unawaited(
    SemanticsService.sendAnnouncement(
      View.of(context),
      words,
      Directionality.of(context),
    ),
  );

  String _stepWords(int step) =>
      'Step $step of ${AppNewAd.steps}, ${_names[step - 1]}';

  void _open(int step) {
    FocusManager.instance.primaryFocus?.unfocus();
    context.read<PostListingViewModel>().openStep(step);
  }

  void _next() {
    final vm = context.read<PostListingViewModel>();
    final missing = vm.check(step: vm.step);
    if (missing != null) return _show(missing);
    _open(vm.step + 1);
    _say(_stepWords(vm.step));
  }

  /// One step back, and from the first one off the page.
  Future<void> _back() async {
    final vm = context.read<PostListingViewModel>();
    if (vm.busy) return;
    if (vm.step > 1) {
      _open(vm.step - 1);
      _say(_stepWords(vm.step));
      return;
    }
    if (!vm.changed || await _mayLeave(vm.isEditing)) {
      if (mounted) Navigator.pop(context);
    }
  }

  Future<bool> _mayLeave(bool editing) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          editing ? 'Leave without saving?' : 'Leave without posting?',
        ),
        content: Text(
          editing
              ? 'Your changes will be lost.'
              : 'Your photos and words will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Leave', style: TextStyle(color: c.colors.danger)),
          ),
        ],
      ),
    );
    return leave == true;
  }

  /// Opens the step of [part], brings what is missing into view, and says it.
  void _show(AdPart part) {
    final vm = context.read<PostListingViewModel>();
    final words = vm.wrong(part);
    final other = vm.step != part.step;
    _open(part.step);
    _say([if (other) _stepWords(part.step), ?words].join('. '));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final at = _parts[part]!.currentContext;
      if (!mounted || at == null) return;
      final box = at.findRenderObject()!;
      final page = RenderAbstractViewport.of(box);
      final now = Scrollable.of(at).position.pixels;
      final seen =
          now <= page.getOffsetToReveal(box, 0).offset &&
          now >= page.getOffsetToReveal(box, 1).offset;
      if (seen) return;
      unawaited(
        Scrollable.ensureVisible(
          at,
          alignment: AppNewAd.showAt,
          duration: AppMotion.of(context, AppMotion.standard),
          curve: AppMotion.curve,
        ),
      );
    });
  }

  Future<void> _onPhoto(int index) async {
    final vm = context.read<PostListingViewModel>();
    final action = await askAboutPhoto(context, isCover: index == 0);
    if (!mounted) return;
    switch (action) {
      case AdPhotoAction.cover:
        vm.makeCoverPhoto(index);
      case AdPhotoAction.remove:
        vm.removePhotoAt(index);
      case null:
    }
  }

  Future<void> _pickPlace() async {
    final vm = context.read<PostListingViewModel>();
    final place = await pickListingLocation(context, initial: vm.place);
    if (place != null && mounted) vm.setPlace(place);
  }

  Future<void> _addPhotos() async {
    final vm = context.read<PostListingViewModel>();
    final left = vm.remainingPhotoSlots;
    if (left <= 0) return;

    final source = await showAppSheet<ImageSource>(
      context: context,
      radius: AppNewAd.sheetR,
      handle: const MarketSheetHandle(),
      builder: (c) => AdSheet(
        title: 'Add photos',
        rows: [
          AdSheetRow(
            glyph: AppGlyph.camera,
            name: 'Take a photo',
            onTap: () => Navigator.pop(c, ImageSource.camera),
          ),
          AdSheetRow(
            glyph: AppGlyph.grid,
            name: 'Choose from gallery',
            line: 'Up to $left photos',
            onTap: () => Navigator.pop(c, ImageSource.gallery),
          ),
        ],
      ),
    );
    if (source == null) return;

    final picker = ImagePicker();
    try {
      final files = source == ImageSource.camera
          ? [
              await picker.pickImage(
                source: source,
                maxWidth: 1600,
                maxHeight: 1600,
                imageQuality: 80,
              ),
            ].whereType<XFile>()
          : await picker.pickMultiImage(
              maxWidth: 1600,
              maxHeight: 1600,
              imageQuality: 80,
              limit: left > 1 ? left : null,
            );
      final picked = <ListingPhotoDraft>[];
      for (final f in files.take(left)) {
        picked.add(ListingPhotoDraft(bytes: await f.readAsBytes()));
      }
      if (mounted) vm.addPhotos(picked);
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'Could not open ${source == ImageSource.camera ? 'the camera' : 'your photos'}.',
        );
      }
    }
  }

  Future<void> _pickModel() async {
    final vm = context.read<PostListingViewModel>();
    final picked = await pickAdModel(context);
    if (picked == null) return;
    vm.setModel(picked);
  }

  Future<void> _submit() async {
    final vm = context.read<PostListingViewModel>();
    if (vm.busy) return;
    final missing = vm.check();
    if (missing != null) return _show(missing);
    FocusManager.instance.primaryFocus?.unfocus();
    final res = await vm.submit();
    if (!mounted) return;
    if (res.error != null) {
      showMessage(context, res.error!);
      return;
    }
    if (vm.isEditing) {
      showMessage(context, 'Ad updated', success: true);
      Navigator.pop(context, res.saved);
      return;
    }
    final title = vm.titleController.text.trim();
    final price = amountOf(vm.priceController.text);
    final placeName = vm.place?.name ?? '';
    final nav = Navigator.of(context);
    nav.pushReplacement(
      MaterialPageRoute<bool>(
        builder: (ctx) => AnimatedSuccessView(
          kind: SuccessKind.listing,
          title: 'Your ad is live',
          message:
              'Buyers near you can see it now and will contact you directly.',
          summary: [
            ('Listing', title),
            if (price > 0) ('Asking price', inr(price)),
            if (placeName.isNotEmpty) ('Location', placeName),
          ],
          primaryLabel: 'View listing',
          onPrimary: () => Navigator.pop(ctx, true),
          secondaryLabel: 'Done',
          onSecondary: () => Navigator.pop(ctx, false),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Consumer<PostListingViewModel>(
    builder: (context, vm, _) => PopScope(
      canPop: vm.step == 1 && !vm.changed && !vm.busy,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) unawaited(_back());
      },
      child: RepairStepPage(
        title: vm.isEditing ? 'Edit your ad' : 'Sell your phone',
        under: vm.isEditing ? null : 'Free ad · buyers contact you directly',
        step: vm.step,
        steps: AppNewAd.steps,
        label: _names[vm.step - 1],
        bar: _bar(vm),
        // While the ad is being sent nothing of it can change any more.
        child: AbsorbPointer(
          absorbing: vm.busy,
          child: SingleChildScrollView(
            // Another one for each step: it opens at its top.
            key: ValueKey(vm.step),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding:
                RepairStepPage.sides(context) +
                EdgeInsets.only(
                  top: AppSell.pageTop,
                  bottom:
                      AppSell.pageFoot + MediaQuery.paddingOf(context).bottom,
                ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: switch (vm.step) {
                1 => _photosAndPhone(vm),
                2 => _condition(vm),
                _ => _priceAndContact(vm),
              },
            ),
          ),
        ),
      ),
    ),
  );

  Widget _bar(PostListingViewModel vm) {
    final send = switch ((vm.isEditing, vm.busy)) {
      (true, true) => 'Saving…',
      (true, false) => 'Save changes',
      (false, true) => 'Posting…',
      (false, false) => 'Post my ad',
    };
    if (vm.step == AppNewAd.steps) {
      return SellBar(label: send, onPressed: vm.busy ? null : _submit);
    }
    return SellBar(
      label: 'Continue',
      arrow: true,
      onPressed: vm.busy ? null : _next,
      beside: vm.isEditing ? send : null,
      onBeside: vm.busy ? null : _submit,
    );
  }

  List<Widget> _photosAndPhone(PostListingViewModel vm) => [
    SellHeading(
      'Photos',
      first: true,
      hint:
          'Add up to ${PostListingViewModel.maxPhotos}. The first photo is the cover.',
      end: '${vm.photos.length} of ${PostListingViewModel.maxPhotos}',
    ),
    AdPhotos(
      photos: vm.photos,
      onAdd: _addPhotos,
      onPhoto: _onPhoto,
      onRemove: vm.removePhotoAt,
    ),
    AdWrong(vm.wrong(AdPart.photos), key: _parts[AdPart.photos]),
    const SellHeading('Your phone'),
    AdPhone(vm: vm, onModel: _pickModel, titleKey: _parts[AdPart.title]!),
  ];

  List<Widget> _condition(PostListingViewModel vm) => [
    const SellHeading('Condition *', first: true),
    AdConditions(chosen: vm.condition, onChoose: vm.setCondition),
    AdWrong(vm.wrong(AdPart.condition), key: _parts[AdPart.condition]),
    const SellHeading('How old is it?'),
    AdPicks(
      choices: PostListingViewModel.ages,
      chosen: vm.age,
      onPick: vm.toggleAge,
    ),
    const SizedBox(height: AppNewAd.extrasTop),
    AdExtras(bill: vm.bill, box: vm.box, onBill: vm.setBill, onBox: vm.setBox),
  ];

  List<Widget> _priceAndContact(PostListingViewModel vm) => [
    const SellHeading('Price *', first: true),
    AmountField(
      controller: vm.priceController,
      label: ['Price', ?vm.wrong(AdPart.price)].join(', '),
      digits: PostListingViewModel.priceDigits,
      height: AppNewAd.price,
      radius: AppNewAd.priceR,
      style: AppNewAd.amount(context.text),
      hint: '25,000',
      lit: true,
      wrong: vm.wrong(AdPart.price) != null,
    ),
    AdWrong(vm.wrong(AdPart.price), key: _parts[AdPart.price]),
    const SellHeading(
      'Description',
      hint: 'Battery health, repairs, scratches, why you’re selling…',
    ),
    AdDescription(controller: vm.descriptionController),
    const SellHeading(
      'Location & contact',
      hint: 'Pick the area on the map.\nBuyers nearby find your ad first.',
    ),
    AdPlace(place: vm.place, onTap: _pickPlace),
    AdWrong(vm.wrong(AdPart.place), key: _parts[AdPart.place]),
    const SizedBox(height: AppNewAd.gap),
    SellField(
      key: _parts[AdPart.phone],
      label: 'Mobile number *',
      before: '+91',
      controller: vm.phoneController,
      keyboard: TextInputType.phone,
      autofill: AutofillHints.telephoneNumberNational,
      action: TextInputAction.done,
      formatters: const [MobileNumberFormatter()],
      wrong: vm.wrong(AdPart.phone),
    ),
    const SizedBox(height: AppNewAd.chatTop),
    AdSwitch(
      label: 'Buyers can WhatsApp me',
      on: vm.whatsapp,
      onChanged: vm.setWhatsapp,
    ),
    const SizedBox(height: AppNewAd.noteTop),
    const AdNote(),
  ];
}
