import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/design/icon_states.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/format.dart';
import '../../state/auth_state.dart';
import '../../state/cart_state.dart';
import '../../theme/theme.dart';
import '../../ui/components/components.dart';
import '../cart/cart_screen.dart';
import '../login/login_screen.dart';
import '../shop/widgets/renewed_explainer_sheet.dart';
import 'product_details_view_model.dart';
import 'widgets/more_phones.dart';
import 'widgets/product_exchange_card.dart';
import 'widgets/product_included_tiles.dart';
import 'widgets/product_options_card.dart';
import 'widgets/product_specs_card.dart';
import 'widgets/product_stage.dart';
import 'widgets/product_summary.dart';

class ProductScreen extends StatelessWidget {
  final int productId;
  final Object? heroTag;

  const ProductScreen({super.key, required this.productId, this.heroTag});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ProductDetailsViewModel(productId: productId)..load(),
      child: _ProductView(heroTag: heroTag),
    );
  }
}

class _ProductView extends StatefulWidget {
  final Object? heroTag;

  const _ProductView({this.heroTag});

  @override
  State<_ProductView> createState() => _ProductViewState();
}

class _ProductViewState extends State<_ProductView> {
  /// Saved for later. Held on the screen rather than in a store: nothing
  /// behind this page persists a shop wishlist yet, so the heart remembers
  /// the tap and nothing more.
  bool _saved = false;

  Future<void> _share(Map<String, dynamic> product) async {
    final name = displayName(product['name']);
    await Clipboard.setData(ClipboardData(text: name));
    if (!mounted) return;
    showAppToast(context, 'Copied "$name"');
  }

  /// Battery health, wherever the backend happened to put it.
  String? _batteryHealth(Map<String, dynamic> p, Map specs) {
    for (final raw in [p['battery_health'], specs['battery_health']]) {
      final s = raw?.toString().trim();
      if (s != null && s.isNotEmpty && s != 'false' && s != 'null') return s;
    }
    return null;
  }

  /// The grade attribute's own values, as the explainer's grade cards.
  ///
  /// Everything shown — the names, what each one means, the photograph of a
  /// phone in that condition — is the catalogue's. The sheet is a view of the
  /// attribute the shopper is choosing from, not a second description of it
  /// that could drift away from the first.
  List<RenewedGrade> _grades(Map<String, dynamic> p) {
    for (final a in (p['attributes'] as List? ?? const [])) {
      if (!ProductOptionsCard.isGrade(a['name'])) continue;
      return [
        for (final v in (a['values'] as List? ?? const []))
          RenewedGrade(
            name: '${v['name'] ?? ''}',
            description: v['description']?.toString(),
            imageUrl: v['image']?.toString(),
          ),
      ];
    }
    return const [];
  }

  void _openGradeGuide(Map<String, dynamic> p) {
    final months = (p['warranty_months'] ?? 0) as int;
    showRenewedExplainer(
      context,
      title: 'Grade guide',
      subtitle:
          'Every grade is the same phone, checked and graded on how it looks '
          'and how it has been used. The price follows the grade.',
      benefits: [
        if (months > 0)
          RenewedBenefit(
            icon: TrustRow.glyphFor('warranty'),
            title: '$months-month warranty',
            detail: 'On every grade, from Fair to Excellent.',
          ),
      ],
      grades: _grades(p),
    );
  }

  void _openBag() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const CartScreen()),
  );

  void _addToBag(ProductDetailsViewModel vm) {
    final p = vm.product!;
    final variant = vm.selectedVariant!;
    AppHaptics.light();
    context.read<CartState>().add(
      CartItem(
        productId: variant['product_id'] as int,
        templateId: (p['id'] as num?)?.toInt(),
        name: vm.variantName,
        image: vm.gallery.isEmpty ? null : vm.gallery.first.url,
        price: (variant['price'] as num).toDouble(),
      ),
    );
  }

  /// "Notify me", and the same button a second time.
  Future<void> _notifyMe(ProductDetailsViewModel vm) async {
    final wanted = !vm.isWaiting;
    if (wanted && !context.read<AuthState>().loggedIn) {
      if (!await ensureLoggedIn(context) || !mounted) return;
      // Somebody who asked last week and had been signed out since is already
      // on the list.
      await vm.checkAlerts();
      if (!mounted || vm.isWaiting) return;
    }
    final problem = await vm.setAlert(wanted);
    if (!mounted) return;
    AppHaptics.light();
    showAppToast(
      context,
      problem != null
          ? '$problem'
          : wanted
          ? "We'll tell you when it is back in stock"
          : "We won't send you a message about this phone",
      kind: problem != null ? MessageKind.problem : MessageKind.done,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProductDetailsViewModel>(
      builder: (context, vm, _) {
        final p = vm.product;
        final failed = vm.error != null && p == null;

        return SheetScaffold(
          backdrop: DecoratedBox(
            decoration: BoxDecoration(gradient: AppProduct.light),
          ),
          topBar: (context, solid) => _bar(context, vm, solid),
          header: failed
              ? const SizedBox(height: AppSpacing.s8)
              : ProductStage(
                  photos: p == null ? null : vm.gallery,
                  name: displayName(p?['name']),
                  shownIn: vm.shownIn,
                  heroTag: widget.heroTag,
                ),
          slivers: [
            if (failed)
              SliverFillRemaining(
                hasScrollBody: false,
                child: IconErrorState(error: vm.error, onRetry: vm.load),
              )
            else
              SliverToBoxAdapter(
                child: p == null
                    ? const ShimmerDetail(showHero: false)
                    : _sheet(context, vm, p),
              ),
          ],
          bottomBar: p == null ? null : _buyBar(context, vm),
        );
      },
    );
  }

  Widget _bar(BuildContext context, ProductDetailsViewModel vm, bool solid) {
    final p = vm.product;
    return Padding(
      // The circles line up with the page's edge; their tap areas run past it.
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page - (AppSize.minTap - AppProduct.barDisc) / 2,
      ),
      child: Row(
        children: [
          _BarIcon(
            glyph: AppGlyph.arrowLeft,
            label: 'Back',
            solid: solid,
            onTap: () => Navigator.maybePop(context),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: p == null
                ? const SizedBox.shrink()
                // The name appears once the sheet has reached the bar, so the
                // stage stays clear and a long page never loses track of which
                // phone it is about.
                : AnimatedOpacity(
                    opacity: solid ? 1 : 0,
                    duration: AppMotion.of(context, AppMotion.standard),
                    child: ExcludeSemantics(
                      excluding: !solid,
                      child: Text(
                        displayName(p['name']),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.cardTitle,
                      ),
                    ),
                  ),
          ),
          if (p != null) ...[
            _BarIcon(
              glyph: AppGlyph.share,
              label: 'Share',
              solid: solid,
              onTap: () => _share(p),
            ),
            _BarDisc(
              solid: solid,
              child: HeartButton(
                saved: _saved,
                onPhoto: false,
                onChanged: (v) => setState(() => _saved = v),
              ),
            ),
          ],
          Selector<CartState, int>(
            selector: (_, cart) => cart.count,
            builder: (context, count, _) => _BarDisc(
              solid: solid,
              child: MotionGlyphButton(
                motion: GlyphMotion.bag,
                semanticLabel: count > 0
                    ? 'Bag, $count ${count == 1 ? 'item' : 'items'}'
                    : 'Bag',
                count: count,
                size: AppSize.icon,
                onPressed: _openBag,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sheet(
    BuildContext context,
    ProductDetailsViewModel vm,
    Map<String, dynamic> p,
  ) {
    final specs = (p['specs'] as Map?) ?? const {};
    final attributes = (p['attributes'] as List?) ?? const [];
    final variant = vm.selectedVariant;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: AppSpacing.pageH,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProductSummary(
                  product: p,
                  price: vm.price,
                  mrp: vm.mrp,
                  savingPct: vm.savingPct,
                  chosenNames: vm.chosenNames,
                  soldOut: variant != null && !vm.inStock,
                ),
                if (attributes.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s32),
                  ProductOptionsCard(
                    attributes: attributes,
                    chosen: vm.chosen,
                    isAvailable: vm.isAvailable,
                    onSelect: vm.pickOption,
                    photoOf: vm.colourPhoto,
                    priceOf: vm.optionPrice,
                    mrp: vm.mrp,
                    savingOn: vm.savingOn,
                    onGradeGuide: _grades(p).isEmpty
                        ? null
                        : () => _openGradeGuide(p),
                  ),
                ],
                if (!vm.inStock) ...[
                  const SizedBox(height: AppSpacing.s24),
                  AppNotice(_soldOutNote(vm), tone: NoticeTone.soldOut),
                ],
                const SizedBox(height: AppSpacing.s32),
                const ProductExchangeCard(),
                if (specs.values.any((v) => v != null && v != false)) ...[
                  const SizedBox(height: AppSpacing.s32),
                  ProductSpecsCard(specs: specs),
                ],
                const SizedBox(height: AppSpacing.s20),
                // The promises close the page. They are reassurance rather than
                // a thing to decide on, so they sit after the choices and the
                // specification, where a reader who has worked their way down
                // finishes on them.
                ProductIncludedTiles(
                  warrantyMonths: (p['warranty_months'] ?? 0) as int,
                  batteryHealth: _batteryHealth(p, specs),
                ),
              ],
            ),
          ),
          if (vm.more.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s32),
            MorePhones(
              products: vm.more,
              onTap: (other) => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProductScreen(productId: other['id'] as int),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _soldOutNote(ProductDetailsViewModel vm) {
    if (vm.selectedVariant == null) {
      return 'That combination is not available. Try another choice.';
    }
    final ask = !vm.canAsk
        ? ''
        : vm.isWaiting
        ? ' We will tell you when it is back.'
        : ' Tap Notify me and we will tell you when it is back.';
    return vm.anyInStock
        ? 'This choice is out of stock. Try another one.$ask'
        : 'This phone is out of stock.$ask';
  }

  Widget _buyBar(BuildContext context, ProductDetailsViewModel vm) {
    return Selector<CartState, int>(
      selector: (_, cart) {
        final pid = vm.selectedVariant?['product_id'];
        if (pid == null) return 0;
        for (final item in cart.items) {
          if (item.productId == pid) return item.qty;
        }
        return 0;
      },
      builder: (context, qty, _) {
        final amount = inr(vm.price);
        final note = vm.saving > 0 ? 'You save ${inr(vm.saving)}' : null;
        if (vm.inStock) {
          final inBag = qty > 0;
          return StickyActionBar(
            amount: amount,
            note: note,
            actionIcon: AppGlyph.bag,
            actionLabel: inBag ? 'Go to bag ($qty)' : 'Add to bag',
            onAction: inBag ? _openBag : () => _addToBag(vm),
          );
        }
        // An older server cannot tell anybody anything, and a combination that
        // does not exist will never be back.
        if (!vm.canAsk) {
          return StickyActionBar(
            amount: amount,
            note: note,
            actionLabel: 'Out of stock',
          );
        }
        return StickyActionBar(
          amount: amount,
          note: note,
          actionIcon: vm.isWaiting ? AppGlyph.check : AppGlyph.bell,
          actionLabel: vm.isWaiting ? "We'll tell you" : 'Notify me',
          actionSemantics: vm.isWaiting
              ? "We'll tell you when it is back. Tap to cancel"
              : 'Notify me when it is back in stock',
          done: vm.isWaiting,
          busy: vm.alertBusy,
          onAction: () => _notifyMe(vm),
        );
      },
    );
  }
}

/// An icon on the bar, in its white circle.
class _BarIcon extends StatelessWidget {
  final AppGlyph glyph;
  final String label;
  final bool solid;
  final VoidCallback onTap;

  const _BarIcon({
    required this.glyph,
    required this.label,
    required this.solid,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => _BarDisc(
    solid: solid,
    child: AppPressable(
      onTap: onTap,
      semanticLabel: label,
      child: Center(child: AppIcon(glyph, size: AppSize.icon)),
    ),
  );
}

/// The white circle behind an icon on the bar: drawn at 44, tapped at 48. On
/// the solid bar, which is white itself, it takes the page's pale ground.
class _BarDisc extends StatelessWidget {
  final bool solid;
  final Widget child;

  const _BarDisc({required this.solid, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox.square(
      dimension: AppSize.minTap,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.standard),
            curve: AppMotion.curve,
            width: AppProduct.barDisc,
            height: AppProduct.barDisc,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: solid
                  ? colors.surfaceMuted
                  : colors.surface.withValues(
                      alpha: AppProduct.barDiscStrength,
                    ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
