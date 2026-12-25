import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../state/wishlist_controller.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';
import '../models/home_layout_model.dart';
import 'home_heading.dart';
import 'wishlist_card.dart';

/// Today's deals: a navy block with a live countdown, over the phones in the
/// campaign on white cards, two to a row.
///
/// The clock is synchronised to the server, and the section hides itself once
/// the campaign has run out, so a cached layout can never show an expired sale.
///
/// The block is [AppMasthead.ground] rather than a colour the campaign names. A
/// campaign that can send its own background can send one that white words
/// cannot be read on, or that clashes with the rest of the page.
class CountdownSaleSection extends StatefulWidget {
  final HomeSectionModel section;
  final Duration serverClockOffset;
  final WishlistController wishlist;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;
  final ValueChanged<NavActionModel> onAction;

  const CountdownSaleSection({
    super.key,
    required this.section,
    required this.serverClockOffset,
    required this.wishlist,
    required this.onProductTap,
    required this.onAction,
  });

  @override
  State<CountdownSaleSection> createState() => _CountdownSaleSectionState();
}

class _CountdownSaleSectionState extends State<CountdownSaleSection> {
  Timer? _ticker;
  Duration _remaining = Duration.zero;
  bool _expired = false;

  DateTime? get _endUtc => widget.section.campaign?.dateEnd;

  @override
  void initState() {
    super.initState();
    _syncRemaining();
    // The ticker is armed in didChangeDependencies, not here: it asks whether
    // the section is offstage, and an inherited widget cannot be read during
    // initState. didChangeDependencies runs immediately after, so the clock
    // still starts on the first frame.
  }

  @override
  void didUpdateWidget(covariant CountdownSaleSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.section.campaign?.dateEnd != _endUtc ||
        oldWidget.serverClockOffset != widget.serverClockOffset) {
      _syncRemaining();
      _startTicker();
    }
  }

  void _syncRemaining() {
    final end = _endUtc;
    if (end == null) {
      _remaining = Duration.zero;
      _expired = false;
      return;
    }
    final serverNow = DateTime.now().toUtc().add(widget.serverClockOffset);
    final diff = end.difference(serverNow);
    if (diff.isNegative || diff.inSeconds <= 0) {
      _remaining = Duration.zero;
      _expired = true;
    } else {
      _remaining = diff;
      _expired = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Stops the once-a-second rebuild while the Store is offstage behind
    // another tab, and starts it again on the way back. The clock is re-read
    // from the server offset on every tick, so nothing drifts while it is
    // stopped — the next tick shows the right time, not a resumed one.
    _startTicker();
  }

  void _startTicker() {
    _ticker?.cancel();
    if (_endUtc == null || _expired) return;
    if (!mounted || !TickerMode.valuesOf(context).enabled) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final prevExpired = _expired;
      setState(_syncRemaining);
      if (_expired && !prevExpired) _ticker?.cancel();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// The clock, as figures and what they count.
  ///
  /// Days lead only while there are days left.
  List<_Part> _countdownParts(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final days = d.inDays;
    final hours = d.inHours.remainder(24);
    return [
      if (days > 0) (figure: '$days', unit: days == 1 ? 'day' : 'days'),
      (figure: two(hours), unit: hours == 1 ? 'hour' : 'hours'),
      (figure: two(d.inMinutes.remainder(60)), unit: 'min'),
      (figure: two(d.inSeconds.remainder(60)), unit: 'sec'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (_expired) return const SizedBox.shrink();
    final camp = widget.section.campaign;
    final serverNow = DateTime.now().toUtc().add(widget.serverClockOffset);
    if (camp != null && !camp.isActiveAt(serverNow)) {
      return const SizedBox.shrink();
    }

    final cfg = widget.section.config;
    final products = _buyableFirst(
      widget.section.products,
    ).take(cfg.limit).toList();
    if (products.isEmpty) return const SizedBox.shrink();

    final title = widget.section.title ?? camp?.name ?? "Today's deals";
    // What the campaign says about itself, before what the section says.
    final subtitle = [
      camp?.discountLabel,
      widget.section.subtitle,
      camp?.name,
    ].firstWhere((line) => (line ?? '').isNotEmpty, orElse: () => null);
    final ground = AppMasthead.ground(context.colors);

    return Padding(
      padding: AppSpacing.pageH,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: ground,
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadius.sheet),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            AppSpacing.s12,
            AppSpacing.s16,
            AppSpacing.s16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InverseColors(
                ground: ground.colors.first,
                child: _SaleHeading(
                  title: title,
                  subtitle: subtitle == title ? null : subtitle,
                  link: cfg.viewAllLabel,
                  onLink:
                      cfg.showViewAll && widget.section.action.type != 'none'
                      ? () => widget.onAction(widget.section.action)
                      : null,
                  clock: _endUtc == null ? null : _countdownParts(_remaining),
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              _cards(products),
            ],
          ),
        ),
      ),
    );
  }

  /// The phones that can still be bought, and then the ones that are gone: a
  /// sale should not open with a phone nobody can have.
  static List<Map<String, dynamic>> _buyableFirst(
    List<Map<String, dynamic>> products,
  ) {
    bool gone(Map<String, dynamic> p) => p['in_stock'] == false;
    return [...products.where((p) => !gone(p)), ...products.where(gone)];
  }

  Widget _cards(List<Map<String, dynamic>> products) {
    final scope = 'flash-${widget.section.id}';
    return LayoutBuilder(
      builder: (context, box) {
        final sale = ProductCardSale.of(
          context,
          products,
          width: (box.maxWidth - AppSpacing.grid) / 2,
        );
        return GridView.builder(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: products.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: AppSpacing.grid,
            crossAxisSpacing: AppSpacing.grid,
            mainAxisExtent: sale.heightOf(context),
          ),
          itemBuilder: (_, i) {
            final p = products[i];
            return WishlistCard(
              wishlist: widget.wishlist,
              productId: p['id'] as int? ?? 0,
              builder: (favourited, onChanged) => ProductCard(
                product: p,
                saved: favourited,
                onSavedChanged: onChanged,
                sale: sale,
                onTap: () => widget.onProductTap(p, scope),
              ),
            );
          },
        );
      },
    );
  }
}

typedef _Part = ({String figure, String unit});

/// The words over the cards: what the sale is, the way to all of it, and how
/// long is left.
class _SaleHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String link;
  final VoidCallback? onLink;
  final List<_Part>? clock;

  const _SaleHeading({
    required this.title,
    required this.subtitle,
    required this.link,
    required this.onLink,
    required this.clock,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.minTap),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.section,
                  ),
                ),
              ),
              if (onLink case final onTap?)
                HeadingLink(label: link, title: title, onTap: onTap),
            ],
          ),
        ),
        if (subtitle case final line?) Text(line, style: text.bodySmall),
        if (clock case final parts?) ...[
          const SizedBox(height: AppSpacing.s12),
          _Clock(parts: parts),
        ],
      ],
    );
  }
}

/// How long is left: "Ends in", and a figure over its unit for each part, with
/// a fine line between them.
///
/// Where the words and the figures do not fit beside each other, at a large
/// text size on a narrow phone, the words go above.
class _Clock extends StatelessWidget {
  final List<_Part> parts;

  const _Clock({required this.parts});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final figure = AppHome.saleFigure(text);
    final unit = AppHome.saleUnit(text);
    final words = Text(
      'Ends in',
      style: text.label.copyWith(color: AppHome.saleEnds(colors)),
    );

    Widget figures({required bool ruled}) => Row(
      children: [
        for (final (i, part) in parts.indexed)
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: ruled || i > 0
                    ? Border(
                        left: BorderSide(
                          color: colors.border,
                          width: AppSize.hairline,
                        ),
                      )
                    : null,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s4,
                  ),
                  child: Column(
                    children: [
                      Text(part.figure, style: figure),
                      Text(part.unit, style: unit),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    return Semantics(
      // Without the seconds, which would be out of date before they were read.
      label:
          'Ends in ${parts.where((p) => p.unit != 'sec').map((p) => '${int.parse(p.figure)} ${p.unit == 'min' ? 'minutes' : p.unit}').join(', ')}',
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final scaler = MediaQuery.textScalerOf(context);
          final widest = parts.fold(
            0.0,
            (most, part) => math.max(
              most,
              math.max(
                labelWidth(context, part.figure, figure, scaler),
                labelWidth(context, part.unit, unit, scaler),
              ),
            ),
          );
          final needed =
              labelWidth(context, 'Ends in', text.label, scaler) +
              AppSpacing.s16 +
              (widest + AppSpacing.s4 * 2 + AppSize.hairline) * parts.length;
          if (needed > box.maxWidth) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                words,
                const SizedBox(height: AppSpacing.s4),
                figures(ruled: false),
              ],
            );
          }
          return Row(
            children: [
              words,
              const SizedBox(width: AppSpacing.s16),
              Expanded(child: figures(ruled: true)),
            ],
          );
        },
      ),
    );
  }
}
