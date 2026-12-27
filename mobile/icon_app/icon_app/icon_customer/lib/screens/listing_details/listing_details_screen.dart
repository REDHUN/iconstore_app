import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/listing_picture.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/format.dart';
import '../../state/auth_state.dart';
import '../../state/market_state.dart';
import '../../theme/theme.dart';
import '../../ui/components/components.dart';
import '../chat_thread/chat_thread_screen.dart';
import '../login/login_screen.dart';
import '../market/widgets/market_blocks.dart';
import '../post_listing/post_listing_screen.dart';
import 'listing_details_view_model.dart';
import 'widgets/listing_action_bars.dart';
import 'widgets/listing_gallery.dart';
import 'widgets/listing_inspected_banner.dart';
import 'widgets/listing_report.dart';
import 'widgets/listing_seller_card.dart';
import 'widgets/listing_specs_card.dart';
import 'widgets/listing_stats_card.dart';
import 'widgets/listing_summary.dart';
import 'widgets/listing_top_bar.dart';

class ListingScreen extends StatelessWidget {
  final int listingId;

  const ListingScreen({super.key, required this.listingId});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => ListingDetailsViewModel(
        listingId: listingId,
        marketState: c.read<MarketState>(),
      )..load(),
      child: _ListingView(listingId: listingId),
    );
  }
}

class _ListingView extends StatefulWidget {
  final int listingId;

  const _ListingView({required this.listingId});

  @override
  State<_ListingView> createState() => _ListingViewState();
}

class _ListingViewState extends State<_ListingView> {
  /// The photos that fill the area, which may be dark under the clock.
  final _filling = <String>{};

  void _onShape(String url, PictureShape shape) {
    if (!shape.clear && _filling.add(url)) setState(() {});
  }

  Future<String?> _contactPhone(BuildContext context) async {
    final vm = context.read<ListingDetailsViewModel>();
    if (!context.read<AuthState>().loggedIn) {
      if (!await ensureLoggedIn(context)) return null;
      await vm.load();
    }
    final res = await vm.revealContactPhone();
    if (res.error != null && context.mounted) {
      showMessage(context, res.error!);
      return null;
    }
    return res.phone;
  }

  Future<void> _call(BuildContext context) async {
    final phone = await _contactPhone(context);
    if (phone != null) await launchUrl(Uri.parse('tel:+91$phone'));
  }

  Future<void> _whatsapp(BuildContext context, Map<String, dynamic> l) async {
    final phone = await _contactPhone(context);
    if (phone == null) return;
    final text = Uri.encodeComponent(
      'Hi, I saw your ad "${l['title']}" for ${inr(l['price'] as num?)} on iCON. Is it still available?',
    );
    final ok = await launchUrl(
      Uri.parse('https://wa.me/91$phone?text=$text'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && context.mounted) {
      showMessage(context, 'WhatsApp is not installed');
    }
  }

  Future<void> _chat(BuildContext context, Map<String, dynamic> l) async {
    await openChatForListing(context, l);
    if (context.mounted) context.read<MarketState>().refreshUnread();
  }

  Future<void> _setState(BuildContext context, String state) async {
    final vm = context.read<ListingDetailsViewModel>();
    final res = await vm.updateStatus(state);
    if (!context.mounted) return;
    if (res.error != null) {
      showMessage(context, res.error!);
      return;
    }
    if (res.removed) {
      showMessage(context, 'Ad removed', success: true);
      Navigator.pop(context, true);
      return;
    }
    showMessage(
      context,
      state == 'sold'
          ? 'Marked as sold. Congratulations!'
          : 'Your ad is live again',
      success: true,
    );
  }

  Future<void> _confirmRemove(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Remove this ad?'),
        content: const Text(
          'Buyers will no longer see it. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(
              'Remove',
              style: TextStyle(color: context.colors.danger),
            ),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) _setState(context, 'removed');
  }

  Future<void> _report(BuildContext context) async {
    if (!await ensureLoggedIn(context) || !context.mounted) return;
    final reason = await pickReportReason(context);
    if (reason == null || !context.mounted) return;
    final err = await context.read<ListingDetailsViewModel>().reportListing(
      reason,
    );
    if (!context.mounted) return;
    if (err != null) {
      showMessage(context, err);
    } else {
      showMessage(context, 'Thanks. We’ll review this ad.', success: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ListingDetailsViewModel>(
      builder: (context, vm, _) {
        final l = vm.listing;
        final mine = l?['is_mine'] == true;
        final photos = [
          for (final m in (l?['images'] as List?) ?? const []) '${m['url']}',
        ];
        final index = photos.isEmpty
            ? 0
            : vm.photoIndex.clamp(0, photos.length - 1);
        final page = Theme.of(context);
        return SheetScaffold(
          stageGround: AppListing.stageGround(context.colors),
          barVeil: photos.isNotEmpty && _filling.contains(photos[index])
              ? AppListing.veil
              : null,
          raisedBar: true,
          overlap: AppListing.overlap,
          backdrop: l == null
              ? null
              : ListingGallery(
                  photos: photos,
                  name: '${l['title']}',
                  index: index,
                  onPageChanged: vm.setPhotoIndex,
                  onShape: _onShape,
                ),
          header: SizedBox(height: _stageRoom(context)),
          // In the colours of the page, whose words are the ones on it.
          topBar: (context, solid) => Theme(
            data: page,
            child: ListingTopBar(
              solid: solid && l != null,
              price: l == null ? '' : inr(l['price'] as num?),
              title: l == null ? '' : '${l['title']}',
              listingId: l == null || mine ? null : widget.listingId,
              onReport: l == null || mine ? null : () => _report(context),
            ),
          ),
          onRefresh: l == null ? null : vm.load,
          slivers: [
            SliverToBoxAdapter(
              child: l != null
                  ? _sheet(context, l, mine: mine)
                  : vm.error == null
                  ? const ShimmerDetail(showHero: false)
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.s24,
                        0,
                        AppSpacing.s24,
                        AppSpacing.s24,
                      ),
                      child: Text('${vm.error}', textAlign: TextAlign.center),
                    ),
            ),
          ],
          bottomBar: l == null ? null : _buttons(context, vm, l, mine: mine),
        );
      },
    );
  }

  /// What is left of the photo's height between the bar and the sheet.
  double _stageRoom(BuildContext context) {
    final room =
        AppListing.stageOf(MediaQuery.sizeOf(context).height) -
        MediaQuery.paddingOf(context).top -
        SheetScaffold.barHeightOf(context) -
        AppListing.overlap;
    return room < 0 ? 0 : room;
  }

  Widget _sheet(
    BuildContext context,
    Map<String, dynamic> l, {
    required bool mine,
  }) {
    final inset = MediaQuery.paddingOf(context);
    final description = '${l['description'] ?? ''}'.trim();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page + inset.left,
        0,
        AppSpacing.page + inset.right,
        AppListing.sheetFoot,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (l['state'] != 'active') ...[
            ListingStateNote(sold: l['state'] == 'sold'),
            const SizedBox(height: AppListing.noteGap),
          ],
          ListingSummary(listing: l),
          if (l['is_inspected'] == true) ...[
            const SizedBox(height: AppListing.noteGap),
            ListingInspectedBanner(listing: l),
          ],
          if (mine) ...[
            const SizedBox(height: AppListing.noteGap),
            ListingStatsCard(listing: l),
          ],
          const SizedBox(height: AppListing.detailsTop),
          ListingSpecsCard(listing: l),
          if (description.isNotEmpty) ...[
            const SizedBox(height: AppListing.descriptionTop),
            const ListingHeading('Description'),
            const SizedBox(height: AppListing.descriptionGap),
            Text(description, style: AppListing.description(context.text)),
          ],
          const SizedBox(height: AppListing.sellerTop),
          ListingSellerCard(listing: l),
          if (!mine) ...[
            const SizedBox(height: AppListing.safeTop),
            MarketSafetyCard(
              lines: const [
                'Meet in a public place and check the phone before paying.',
                'Never pay in advance.',
                'Ask for the bill and check the IMEI (dial *#06#) matches the box.',
              ],
              ground: AppListing.safeGround(context.colors),
            ),
            const SizedBox(height: AppListing.reportTop),
            ListingReportButton(onTap: () => _report(context)),
          ],
        ],
      ),
    );
  }

  Widget? _buttons(
    BuildContext context,
    ListingDetailsViewModel vm,
    Map<String, dynamic> l, {
    required bool mine,
  }) {
    if (mine) {
      return ListingOwnerBar(
        state: '${l['state']}',
        busy: vm.busy,
        onRemove: () => _confirmRemove(context),
        onEdit: () async {
          if (await openPostListing(context, listing: l)) {
            vm.load();
          }
        },
        onToggleSold: () =>
            _setState(context, l['state'] == 'sold' ? 'active' : 'sold'),
      );
    }
    if (l['state'] != 'active') return null;
    return ListingBuyerBar(
      allowWhatsApp: l['contact'] == null || l['contact']['whatsapp'] == true,
      onCall: () => _call(context),
      onWhatsApp: () => _whatsapp(context, l),
      onChat: () => _chat(context, l),
    );
  }
}
