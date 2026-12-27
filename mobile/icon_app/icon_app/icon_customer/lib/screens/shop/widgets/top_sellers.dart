import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/product_price.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';
import '../models/home_layout_model.dart';
import 'home_heading.dart';
import 'ranked_product_list_section.dart';

/// Top Selling Devices in the new home design: the first phone on a large card
/// in its brand's colour, and the others in numbered rows under it.
///
/// The server sends the phones in the order they sell. One that is sold out
/// goes to the end here, because the large card is for a phone that can be
/// bought. "No. 1 best seller" is only written where the shop's own orders say
/// so (`sales_rank`): the first place in this list does not prove it.
class TopSellers extends StatefulWidget {
  final HomeSectionModel section;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;
  final ValueChanged<NavActionModel> onAction;

  const TopSellers({
    super.key,
    required this.section,
    required this.onProductTap,
    required this.onAction,
  });

  @override
  State<TopSellers> createState() => _TopSellersState();
}

/// A phone and its place in the whole list, which it keeps on every tab.
typedef _Placed = ({int place, Map<String, dynamic> product});

bool _inStock(Map<String, dynamic> p) => p['in_stock'] != false;

class _TopSellersState extends State<TopSellers> {
  static const _tabs = ['All', 'iPhone', 'Android'];
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final cfg = section.config;
    final sent = section.products.take(cfg.limit);
    final ordered = [...sent.where(_inStock), ...sent.whereNot(_inStock)];
    if (ordered.isEmpty) return const SizedBox.shrink();

    final all = <_Placed>[
      for (final (i, p) in ordered.indexed) (place: i + 1, product: p),
    ];
    bool apple(_Placed p) => RankedProductListSection.isApple(p.product);
    final iPhones = all.where(apple).toList();
    final android = all.whereNot(apple).toList();
    // A tab that would show the same phones is a control that does nothing.
    final tabbed = iPhones.isNotEmpty && android.isNotEmpty;
    final shown = switch (tabbed ? _tab : 0) {
      1 => iPhones,
      2 => android,
      _ => all,
    };

    final scope = 'ranked-${section.id}';
    Widget phone(_Placed p, {required bool first}) {
      void open() => widget.onProductTap(p.product, scope);
      return first
          ? _Leader(phone: p, config: cfg, heroScope: scope, onTap: open)
          : _Row(phone: p, config: cfg, heroScope: scope, onTap: open);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeHeading(
          section: section,
          onAction: widget.onAction,
          showSubtitle: false,
          gap: tabbed ? AppHome.heading - _Tab.slack : AppHome.heading,
        ),
        if (tabbed)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: AppSpacing.pageH,
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.s8),
                  _Tab(
                    label: _tabs[i],
                    selected: i == _tab,
                    onTap: () => setState(() => _tab = i),
                  ),
                ],
              ],
            ),
          ),
        if (tabbed) const SizedBox(height: AppHome.heading - _Tab.slack),
        Padding(
          padding: AppSpacing.pageH,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < shown.length; i++) ...[
                if (i > 1)
                  Divider(
                    height: AppSize.hairline,
                    thickness: AppSize.hairline,
                    color: context.colors.borderHairline,
                  ),
                phone(shown[i], first: i == 0),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

extension<T> on Iterable<T> {
  Iterable<T> whereNot(bool Function(T) test) => where((e) => !test(e));
}

/// All, iPhone, Android. Drawn 36 high in a tap area of the full 48.
class _Tab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Tab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  /// What the tap area adds above and below.
  static const slack = (AppSize.minTap - AppHome.sellerTab) / 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        child: AppPressable(
          onTap: onTap,
          semanticLabel: label,
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.standard),
              curve: AppMotion.curve,
              constraints: const BoxConstraints(minHeight: AppHome.sellerTab),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              decoration: BoxDecoration(
                color: selected ? colors.headerGround : AppHome.stairs(colors),
                borderRadius: AppRadius.chipR,
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  label,
                  style: context.text.label.copyWith(
                    color: selected
                        ? colors.textOnInverse
                        : colors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the card and the rows both say about a phone.
class _Facts {
  final int place;
  final String name;
  final String? storage;
  final num price;
  final bool from;

  /// 0 where the section does not show savings.
  final int saving;
  final bool inStock;

  /// "No. 1 best seller", or null where the orders do not bear it out.
  final String? claim;

  _Facts(_Placed phone, HomeSectionConfig config)
    : place = phone.place,
      name = displayName(phone.product['name']),
      storage = RankedProductListSection.str(phone.product['storage']),
      price = sellingPriceOf(phone.product),
      from =
          RankedProductListSection.num_(phone.product['variant_count'] ?? 1) >
          1,
      saving = config.showDiscount
          ? RankedProductListSection.num_(phone.product['saving_pct']).toInt()
          : 0,
      inStock = _inStock(phone.product),
      claim = config.showRanking ? _claimOf(phone.product['sales_rank']) : null;

  static String? _claimOf(Object? rank) =>
      rank is int && rank > 0 ? 'No. $rank best seller' : null;

  String spoken({required bool ranked}) => [
    if (claim != null) claim! else if (ranked) 'Number $place',
    name,
    ?storage,
    if (inStock) ...[
      '${from ? 'from ' : ''}${inr(price)}',
      if (saving > 0) '$saving percent off',
    ] else ...[
      'Sold out',
      'Notify me',
    ],
  ].join(', ');
}

Widget _photo(
  _Placed phone,
  String scope, {
  EdgeInsetsGeometry padding = EdgeInsets.zero,
  EdgeInsetsGeometry? cutoutPadding,
}) {
  final id = phone.product['id'];
  final photo = TintedPhoto(
    product: phone.product,
    soldOut: !_inStock(phone.product),
    padding: padding,
    cutoutPadding: cutoutPadding,
  );
  return id is int
      ? Hero(tag: 'product-image-$scope-$id', child: photo)
      : photo;
}

/// The first phone, on a card in its brand's colour.
class _Leader extends StatelessWidget {
  final _Placed phone;
  final HomeSectionConfig config;
  final String heroScope;
  final VoidCallback onTap;

  const _Leader({
    required this.phone,
    required this.config,
    required this.heroScope,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final facts = _Facts(phone, config);
    final strong = AppHome.sellerWord(
      text,
    ).copyWith(color: AppHome.accentOnTint(colors));
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.15;

    return AppPressable(
      onTap: onTap,
      semanticLabel: facts.spoken(ranked: config.showRanking),
      child: ClipRRect(
        borderRadius: AppRadius.heroR,
        child: ColoredBox(
          color: TintedPhoto.groundOf(
            context,
            phone.product,
            soldOut: !facts.inStock,
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final photo = math.min(
                AppHome.leaderPhoto,
                box.maxWidth * AppHome.leaderPhotoShare,
              );
              // Drawn past its share on both sides; the words keep theirs.
              final drawn = phone.product['image_is_cutout'] == true
                  ? photo * AppHome.leaderCutout
                  : photo;
              return Stack(
                children: [
                  Positioned(
                    top: AppSpacing.s12,
                    bottom: AppSpacing.s12,
                    right: AppSpacing.s12 - (drawn - photo) / 2,
                    width: drawn,
                    child: _photo(phone, heroScope),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.s16,
                      AppSpacing.s16,
                      AppSpacing.s12 + photo + AppSpacing.s8,
                      AppSpacing.s16,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppHome.leader - AppSpacing.s16 * 2,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (facts.claim != null) ...[
                                Text(facts.claim!, style: strong),
                                const SizedBox(height: AppSpacing.s4),
                              ],
                              Text(
                                facts.name,
                                maxLines: large ? 5 : 3,
                                overflow: TextOverflow.ellipsis,
                                style: text.sectionSmall,
                              ),
                              if (facts.storage != null)
                                Text(facts.storage!, style: text.bodySmall),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.s16),
                            child: facts.inStock
                                ? Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _Price(
                                        facts,
                                        style: AppHome.leaderPrice(text),
                                      ),
                                      if (facts.saving > 0)
                                        Text(
                                          '${facts.saving}% off',
                                          style: strong,
                                        ),
                                    ],
                                  )
                                : const _SoldOut(
                                    button: _NotifyPill(onTint: true),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// One of the others: its number, its photo and what it costs.
class _Row extends StatelessWidget {
  final _Placed phone;
  final HomeSectionConfig config;
  final String heroScope;
  final VoidCallback onTap;

  const _Row({
    required this.phone,
    required this.config,
    required this.heroScope,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final facts = _Facts(phone, config);
    final number = AppHome.sellerNumber(
      text,
    ).copyWith(color: colors.textTertiary);
    final scaler = MediaQuery.textScalerOf(context);
    // Beside the words the button would squeeze large type to a word a line.
    final below = scaler.scale(1) > 1.15;

    return AppPressable(
      onTap: onTap,
      semanticLabel: facts.spoken(ranked: config.showRanking),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppHome.sellerGap),
        child: Row(
          children: [
            if (config.showRanking)
              SizedBox(
                // One width for every number, so the photos stand in line.
                width: math.max(
                  AppHome.sellerNumberWidth,
                  labelWidth(context, '10', number, scaler) + AppSpacing.s8,
                ),
                child: Text('${facts.place}', style: number),
              ),
            ClipRRect(
              borderRadius: AppRadius.buttonR,
              child: SizedBox.fromSize(
                size: AppHome.sellerPhoto,
                child: _photo(
                  phone,
                  heroScope,
                  padding: const EdgeInsets.all(AppSpacing.s8),
                  cutoutPadding: EdgeInsets.zero,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s16),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    facts.name,
                    maxLines: below ? 4 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppHome.sellerName(text),
                  ),
                  if (facts.storage != null)
                    Text(facts.storage!, style: text.bodySmall),
                  const SizedBox(height: AppSpacing.s4),
                  if (facts.inStock)
                    _Price(facts, style: text.priceSmall)
                  else
                    _SoldOut(button: below ? const _NotifyPill() : null),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            if (facts.inStock)
              AppIcon(
                AppGlyph.chevronRight,
                size: AppSize.icon,
                color: colors.textTertiary,
              )
            else if (!below)
              const _NotifyPill(),
          ],
        ),
      ),
    );
  }
}

/// "From ₹15,999". Never cut short: a price too wide is drawn smaller.
class _Price extends StatelessWidget {
  final _Facts facts;
  final TextStyle style;

  const _Price(this.facts, {required this.style});

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text.rich(
      TextSpan(
        children: [
          if (facts.from)
            TextSpan(text: 'From ', style: context.text.bodySmall),
          TextSpan(text: inr(facts.price), style: style),
        ],
      ),
      maxLines: 1,
    ),
  );
}

class _SoldOut extends StatelessWidget {
  final Widget? button;

  const _SoldOut({this.button});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Sold out', style: context.text.body),
      if (button != null) ...[const SizedBox(height: AppSpacing.s8), button!],
    ],
  );
}

/// The look of a button, and no target of its own: like the rest of the row it
/// opens the phone. A shopper waits for one colour and one storage, and that is
/// where they are chosen.
class _NotifyPill extends StatelessWidget {
  /// On the large card, whose own ground is as pale as the button.
  final bool onTint;

  const _NotifyPill({this.onTint = false});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSize.minTapText),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
      decoration: BoxDecoration(
        color: onTint ? colors.surface : AppHome.stairs(colors),
        borderRadius: AppRadius.chipR,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppIcon(AppGlyph.bell, size: AppSize.iconTab),
            const SizedBox(width: AppSpacing.s4 + 2),
            Text('Notify me', style: context.text.label),
          ],
        ),
      ),
    );
  }
}
