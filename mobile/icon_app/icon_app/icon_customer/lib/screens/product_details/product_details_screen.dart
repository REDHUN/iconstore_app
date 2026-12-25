import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/design/icon_states.dart';
import '../../core/format.dart';
import '../../state/cart_state.dart';
import '../../theme/theme.dart';
import '../../ui/components/components.dart';
import '../cart/cart_screen.dart';
import '../shop/widgets/renewed_explainer_sheet.dart';
import 'product_details_view_model.dart';
import 'widgets/product_exchange_card.dart';
import 'widgets/product_hero.dart';
import 'widgets/product_included_tiles.dart';
import 'widgets/product_options_card.dart';
import 'widgets/product_specs_card.dart';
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
  final ScrollController _scroll = ScrollController();

  /// How far the name has faded into the bar, 0 to 1.
  double _titleShown = 0;

  /// Saved for later. Held on the screen rather than in a store: nothing
  /// behind this page persists a shop wishlist yet, so the heart remembers
  /// the tap and nothing more.
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    // The name appears in the bar only once the hero has scrolled past it, so
    // the top of the page stays as uncluttered as the design asks while a long
    // page never loses track of which phone it is about.
    final next = ((_scroll.offset - _fadeStart) / _fadeRun).clamp(0.0, 1.0);
    if ((next - _titleShown).abs() > 0.01) {
      setState(() => _titleShown = next);
    }
  }

  /// Where the name starts fading in, and over how far. Expressed in the
  /// spacing scale so the two move together with everything else.
  static const _fadeStart = AppSpacing.s48 * 3;
  static const _fadeRun = AppSpacing.s48 + AppSpacing.s12;

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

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

  @override
  Widget build(BuildContext context) {
    return Consumer<ProductDetailsViewModel>(
      builder: (context, vm, _) {
        final colors = context.colors;
        final text = context.text;
        final p = vm.product;
        final variant = vm.selectedVariant;
        final price = vm.price;
        final inStock = vm.inStock;
        final saving = vm.saving;

        return Scaffold(
          backgroundColor: colors.surface,
          body: CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverAppBar(
                pinned: true,
                automaticallyImplyLeading: false,
                titleSpacing: 0,
                backgroundColor: colors.surface,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                systemOverlayStyle: SystemUiOverlayStyle.dark,
                toolbarHeight: AppSize.control + AppSpacing.s12,
                // A hairline instead of the elevation shadow Material draws
                // when content scrolls under a pinned bar: the palette has no
                // drop shadows in it.
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(AppSize.hairline),
                  child: Opacity(
                    opacity: _titleShown,
                    child: Container(
                      height: AppSize.hairline,
                      color: colors.borderHairline,
                    ),
                  ),
                ),
                title: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  child: Row(
                    children: [
                      IconCircleButton(
                        icon: Icons.arrow_back_rounded,
                        semanticLabel: 'Back',
                        onPressed: () => Navigator.maybePop(context),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s8,
                          ),
                          child: p == null
                              ? const SizedBox.shrink()
                              : Opacity(
                                  opacity: _titleShown,
                                  child: Text(
                                    displayName(p['name']),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: text.label,
                                  ),
                                ),
                        ),
                      ),
                      if (p != null) ...[
                        IconCircleButton(
                          icon: Icons.ios_share_rounded,
                          semanticLabel: 'Share',
                          onPressed: () => _share(p),
                        ),
                        HeartButton(
                          saved: _saved,
                          onChanged: (v) => setState(() => _saved = v),
                        ),
                      ],
                      Selector<CartState, int>(
                        selector: (_, cart) => cart.count,
                        builder: (context, count, _) => IconCircleButton(
                          icon: Icons.shopping_cart_outlined,
                          semanticLabel: 'Cart',
                          count: count,
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CartScreen(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Builder(
                  builder: (context) {
                    if (vm.loading && p == null) {
                      return const IconSkeletonLoader(IconSkeleton.detail);
                    }
                    if (vm.error != null && p == null) {
                      return IconErrorState(error: vm.error, onRetry: vm.load);
                    }
                    if (p == null) return const SizedBox.shrink();

                    final specs = (p['specs'] as Map?) ?? const {};
                    final attributes = (p['attributes'] as List?) ?? const [];
                    final hasGrades = _grades(p).isNotEmpty;

                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        AppSpacing.s8,
                        AppSpacing.page,
                        AppSpacing.s32,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ProductHero(
                            urls: vm.galleryUrls,
                            savingPct: vm.savingPct,
                            heroTag: widget.heroTag,
                          ),
                          const SizedBox(height: AppSpacing.s20),
                          ProductSummary(
                            product: p,
                            price: price,
                            mrp: vm.mrp,
                            chosenNames: vm.chosenNames,
                            unphotographedColour: vm.galleryMatchesColour
                                ? null
                                : vm.selectedColourName,
                          ),
                          if (attributes.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.s20),
                            ProductOptionsCard(
                              attributes: attributes,
                              chosen: vm.chosen,
                              isAvailable: vm.isAvailable,
                              onSelect: vm.pickOption,
                              onGradeGuide: hasGrades
                                  ? () => _openGradeGuide(p)
                                  : null,
                            ),
                          ],
                          if (variant == null || !inStock) ...[
                            const SizedBox(height: AppSpacing.s12),
                            AppNotice(
                              variant == null
                                  ? 'That combination is not available. Try '
                                        'another storage or colour.'
                                  : 'That combination is sold out. Try another '
                                        'storage or colour.',
                              tone: NoticeTone.warning,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.s12),
                          const ProductExchangeCard(),
                          if (specs.values.any(
                            (v) => v != null && v != false,
                          )) ...[
                            const SizedBox(height: AppSpacing.s12),
                            ProductSpecsCard(specs: specs),
                          ],
                          const SizedBox(height: AppSpacing.s16),
                          // The promises close the page. They are reassurance
                          // rather than a thing to decide on, so they sit
                          // after the choices and the specification, where a
                          // reader who has worked their way down finishes on
                          // them.
                          ProductIncludedTiles(
                            warrantyMonths: (p['warranty_months'] ?? 0) as int,
                            batteryHealth: _batteryHealth(p, specs),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          bottomNavigationBar: p == null
              ? null
              : Selector<CartState, int>(
                  selector: (_, cart) {
                    final pid = variant?['product_id'];
                    if (pid == null) return 0;
                    for (final item in cart.items) {
                      if (item.productId == pid) return item.qty;
                    }
                    return 0;
                  },
                  builder: (context, qtyInCart, _) {
                    final inBag = inStock && qtyInCart > 0;
                    return StickyActionBar(
                      amount: inr(price),
                      note: saving > 0 ? 'You save ${inr(saving)}' : null,
                      actionIcon: !inStock
                          ? null
                          : inBag
                          ? Icons.shopping_bag_outlined
                          : Icons.shopping_cart_outlined,
                      actionLabel: !inStock
                          ? 'Sold out'
                          : inBag
                          ? 'Go to bag ($qtyInCart)'
                          : 'Add to cart',
                      onAction: !inStock
                          ? null
                          : inBag
                          ? () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CartScreen(),
                              ),
                            )
                          : () {
                              AppHaptics.light();
                              context.read<CartState>().add(
                                CartItem(
                                  productId: variant!['product_id'] as int,
                                  templateId: (p['id'] as num?)?.toInt(),
                                  name: vm.variantName,
                                  image: vm.galleryUrls.isEmpty
                                      ? null
                                      : vm.galleryUrls.first,
                                  price: (variant['price'] as num).toDouble(),
                                ),
                              );
                            },
                    );
                  },
                ),
        );
      },
    );
  }
}
