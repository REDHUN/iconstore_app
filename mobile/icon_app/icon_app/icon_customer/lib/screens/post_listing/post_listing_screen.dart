import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_success_view.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/marketplace_widgets.dart';
import '../../core/format.dart';
import '../../state/auth_state.dart';
import '../../theme/theme.dart';
import '../location_picker/location_picker_screen.dart';
import '../login/login_screen.dart';
import 'post_listing_view_model.dart';
import 'widgets/model_picker_sheet.dart';
import 'widgets/post_photo_strip.dart';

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
  final _form = GlobalKey<FormState>();

  Future<void> _addPhotos() async {
    final vm = context.read<PostListingViewModel>();
    final left = vm.remainingPhotoSlots;
    if (left <= 0) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: context.colors.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SelectTile(
                icon: Icons.photo_camera_outlined,
                title: 'Take a photo',
                selected: false,
                onTap: () => Navigator.pop(c, ImageSource.camera),
              ),
              const SizedBox(height: 8),
              SelectTile(
                icon: Icons.photo_library_outlined,
                title: 'Choose from gallery',
                subtitle: 'Up to $left photos',
                selected: false,
                onTap: () => Navigator.pop(c, ImageSource.gallery),
              ),
            ],
          ),
        ),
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
    final picked = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const ModelPickerSheet(),
    );
    if (picked == null) return;
    vm.setModel(picked);
  }

  Future<void> _submit() async {
    final vm = context.read<PostListingViewModel>();
    final res = await vm.submit(
      formValid: _form.currentState?.validate() ?? false,
    );
    if (!mounted) return;
    if (res.validationError != null) {
      showMessage(context, res.validationError!);
      return;
    }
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
    final price =
        int.tryParse(
          vm.priceController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;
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
  Widget build(BuildContext context) {
    return Consumer<PostListingViewModel>(
      builder: (context, vm, _) => Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              vm.isEditing ? 'Edit your ad' : 'Sell your phone',
              eyebrow: vm.isEditing
                  ? null
                  : 'Free ad · buyers contact you directly',
              back: true,
            ),
            Expanded(
              child: Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    _section(
                      'Photos',
                      'Add up to ${PostListingViewModel.maxPhotos}. The first photo is the cover.',
                    ),
                    PostPhotoStrip(
                      photos: vm.photos,
                      maxPhotos: PostListingViewModel.maxPhotos,
                      onAddPhotos: _addPhotos,
                      onRemoveAt: vm.removePhotoAt,
                      onMakeCoverAt: vm.makeCoverPhoto,
                    ),
                    const SizedBox(height: 26),
                    _section('Your phone', null),
                    SelectTile(
                      icon: Icons.smartphone,
                      title: vm.model == null
                          ? 'Choose model (optional)'
                          : '${vm.model!['display_name']}',
                      subtitle: vm.model == null
                          ? 'Helps buyers find your ad'
                          : 'Tap to change',
                      selected: vm.model != null,
                      trailing: Icon(
                        Icons.chevron_right,
                        color: context.colors.textSecondary,
                      ),
                      onTap: _pickModel,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: vm.titleController,
                      textCapitalization: TextCapitalization.sentences,
                      maxLength: 80,
                      onChanged: (_) => vm.onTitleManuallyEdited(),
                      decoration: const InputDecoration(
                        labelText: 'Ad title *',
                        hintText: 'e.g. iPhone 13, 128 GB, blue',
                        counterText: '',
                      ),
                      validator: (v) => (v ?? '').trim().length < 4
                          ? 'Add a short title'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: vm.storageController,
                      decoration: const InputDecoration(
                        labelText: 'RAM / storage',
                        hintText: '8 / 128 GB',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final s in PostListingViewModel.storages)
                          Pill(
                            s,
                            selected: vm.storageController.text == s,
                            onTap: () => vm.selectStorage(s),
                          ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    _section('Condition *', null),
                    for (final e in kMarketplaceConditions.entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SelectTile(
                          title: e.value.$1,
                          subtitle: e.value.$2,
                          selected: vm.condition == e.key,
                          trailing: Icon(
                            vm.condition == e.key
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: vm.condition == e.key
                                ? context.colors.mainInk
                                : context.colors.textDisabled,
                          ),
                          onTap: () => vm.setCondition(e.key),
                        ),
                      ),
                    const SizedBox(height: 18),
                    _section('How old is it?', null),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final a in PostListingViewModel.ages)
                          Pill(
                            a,
                            selected: vm.age == a,
                            onTap: () => vm.toggleAge(a),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _switch('Original bill available', vm.bill, vm.setBill),
                    _switch('Box and accessories included', vm.box, vm.setBox),
                    const SizedBox(height: 22),
                    _section('Price *', null),
                    TextFormField(
                      controller: vm.priceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(7),
                      ],
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: const InputDecoration(
                        prefixText: '₹  ',
                        hintText: '25000',
                      ),
                      validator: (v) {
                        final n = int.tryParse(v ?? '') ?? 0;
                        return n <= 0
                            ? 'Enter your price'
                            : (n > 1000000 ? 'Price looks too high' : null);
                      },
                    ),
                    const SizedBox(height: 22),
                    _section(
                      'Description',
                      'Battery health, repairs, scratches, why you’re selling…',
                    ),
                    TextFormField(
                      controller: vm.descriptionController,
                      maxLines: 4,
                      maxLength: 3000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Describe your phone honestly',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 22),
                    _section(
                      'Location & contact',
                      'Pick the area on the map. Buyers nearby find your ad first.',
                    ),
                    LocationField(
                      value: vm.place,
                      errorText: vm.placeMissing && vm.place == null
                          ? 'Pick where the phone is'
                          : null,
                      onTap: () async {
                        final place = await pickListingLocation(
                          context,
                          initial: vm.place,
                        );
                        if (place != null && mounted) vm.setPlace(place);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: vm.phoneController,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [
                        AutofillHints.telephoneNumberNational,
                      ],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Mobile number *',
                        prefixText: '+91  ',
                      ),
                      validator: (v) =>
                          RegExp(r'^[6-9]\d{9}$').hasMatch(v ?? '')
                          ? null
                          : 'Enter a valid 10 digit number',
                    ),
                    const SizedBox(height: 6),
                    _switch(
                      'Buyers can WhatsApp me',
                      vm.whatsapp,
                      vm.setWhatsapp,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Your ad goes live right away. Your number is shown only to logged-in iCON users.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: BottomAction(
          child: FilledButton(
            onPressed: vm.busy ? null : _submit,
            child: Text(
              vm.busy
                  ? (vm.isEditing ? 'Saving…' : 'Posting…')
                  : (vm.isEditing ? 'Save changes' : 'Post my ad'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String title, String? hint) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        if (hint != null) ...[
          const SizedBox(height: 2),
          Text(
            hint,
            style: TextStyle(
              fontSize: 12.5,
              color: context.colors.textSecondary,
            ),
          ),
        ],
      ],
    ),
  );

  Widget _switch(String label, bool value, ValueChanged<bool> onChanged) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(label, style: const TextStyle(fontSize: 14.5)),
        value: value,
        activeThumbColor: context.colors.markOn(context.colors.actionPrimary),
        activeTrackColor: context.colors.actionPrimary,
        onChanged: onChanged,
      );
}
