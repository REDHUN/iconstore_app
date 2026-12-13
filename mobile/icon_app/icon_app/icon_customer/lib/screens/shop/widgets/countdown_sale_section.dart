import 'dart:async';

import 'package:flutter/material.dart';

import '../../../common/widgets/animations/animated_page_indicator.dart';
import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../common/widgets/design/icon_product.dart';
import '../../../common/widgets/store_product_widgets.dart';
import '../../../core/colors/app_colors.dart';
import '../../../core/design.dart';
import '../../../state/wishlist_controller.dart';
import 'wishlist_card.dart';
import '../models/home_layout_model.dart';

/// Server-time-synchronized countdown flash sale section.
///
/// Automatically hides itself if the campaign expiration has passed so cached
/// layouts never display expired flash sales indefinitely.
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
  final ScrollController _scroll = ScrollController();
  Timer? _ticker;
  Duration _remaining = Duration.zero;
  bool _expired = false;
  double _page = 0;

  DateTime? get _endUtc => widget.section.campaign?.dateEnd;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _syncRemaining();
    // The ticker is armed in didChangeDependencies, not here: it asks whether
    // the section is offstage, and an inherited widget cannot be read during
    // initState. didChangeDependencies runs immediately after, so the clock
    // still starts on the first frame.
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    final count = widget.section.products.length.clamp(
      0,
      widget.section.config.limit,
    );
    final dots = (count / 2).ceil().clamp(1, 5);
    final next = max <= 0 ? 0.0 : (_scroll.offset / max) * (dots - 1);
    if ((next - _page).abs() > 0.02 && mounted) {
      setState(() => _page = next);
    }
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
      setState(() {
        _syncRemaining();
      });
      if (_expired && !prevExpired) {
        _ticker?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  /// Countdown segments with their unit labels (`d`/`h`/`m` or `h`/`m`/`s`).
  List<(String value, String unit)> _countdownSegments(Duration d) {
    final hours = d.inHours.remainder(24).toString().padLeft(2, '0');
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (d.inDays > 0) {
      return [
        (d.inDays.toString().padLeft(2, '0'), 'd'),
        (hours, 'h'),
        (mins, 'm'),
      ];
    }
    return [(hours, 'h'), (mins, 'm'), (secs, 's')];
  }

  @override
  Widget build(BuildContext context) {
    if (_expired) return const SizedBox.shrink();
    final camp = widget.section.campaign;
    final serverNow = DateTime.now().toUtc().add(widget.serverClockOffset);
    if (camp != null && !camp.isActiveAt(serverNow)) {
      return const SizedBox.shrink();
    }

    final products = widget.section.products;
    if (products.isEmpty && camp?.banner == null) {
      return const SizedBox.shrink();
    }

    final d = IconDesign.of(context);
    final cfg = widget.section.config;
    final bg = iconHexColor(camp?.bgColor ?? cfg.bgColor, d.primary);
    final fg = iconHexColor(camp?.textColor ?? cfg.textColor, AppColors.white);
    final title = widget.section.title ?? camp?.name ?? 'Flash sale';
    final subtitle =
        widget.section.subtitle ??
        camp?.discountLabel ??
        'Prices go back up when time runs out';
    final scope = 'flash-${widget.section.id}';
    final productCount = products.length.clamp(0, cfg.limit);
    final cardHeight = IconProductCard.extentFor(
      context,
      IconProductCardStyle.compact,
    );
    final dotCount = (productCount / 2).ceil().clamp(1, 5);

    final outerHPad = cfg.paddingHorizontal > 0
        ? cfg.paddingHorizontal
        : IconSpace.screen;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: outerHPad),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(IconRadius.xxl),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -50,
            right: -36,
            child: IgnorePointer(
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.white.withValues(alpha: 0.045),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              0,
              IconSpace.lg,
              0,
              IconSpace.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: IconSpace.lg),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: IconPalette.accent,
                          borderRadius: BorderRadius.circular(IconRadius.md),
                        ),
                        child: const Icon(
                          Icons.bolt_rounded,
                          color: IconPalette.onAccent,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: IconSpace.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: IconType.section.copyWith(
                                color: fg,
                                fontSize: 20,
                              ),
                            ),
                            if (subtitle.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: IconType.caption.copyWith(
                                  fontSize: 12,
                                  color: fg.withValues(alpha: 0.78),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (cfg.showViewAll &&
                          widget.section.action.type != 'none') ...[
                        const SizedBox(width: IconSpace.sm),
                        InkWell(
                          onTap: () => widget.onAction(widget.section.action),
                          borderRadius: BorderRadius.circular(IconRadius.sm),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  cfg.viewAllLabel,
                                  style: IconType.viewAll.copyWith(
                                    color: IconPalette.accent,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 14,
                                  color: IconPalette.accent,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (_endUtc != null) ...[
                  const SizedBox(height: IconSpace.md),
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: IconSpace.lg,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: IconSpace.md + 2,
                      vertical: IconSpace.sm + 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(IconRadius.lg),
                    ),
                    child: Row(
                      children: [
                        Text(
                          'Ends in',
                          style: IconType.badge.copyWith(
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.w700,
                            color: IconPalette.accent,
                          ),
                        ),
                        const Spacer(),
                        for (final (i, seg) in _countdownSegments(
                          _remaining,
                        ).indexed) ...[
                          if (i > 0) const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(
                                IconRadius.sm,
                              ),
                            ),
                            child: Text(
                              seg.$1,
                              style: IconType.label.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: fg,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            seg.$2,
                            style: IconType.caption.copyWith(
                              fontSize: 11,
                              color: fg.withValues(alpha: 0.68),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (products.isNotEmpty) ...[
                  const SizedBox(height: IconSpace.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: IconSpace.lg,
                    ),
                    child: SizedBox(
                      height: cardHeight,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final cardWidth =
                              (constraints.maxWidth - IconSpace.grid) / 2;
                          return ListView.separated(
                            controller: _scroll,
                            scrollDirection: Axis.horizontal,
                            padding: EdgeInsets.zero,
                            itemCount: productCount,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: IconSpace.grid),
                            itemBuilder: (_, i) {
                              final p = products[i];
                              final pid = p['id'] as int? ?? 0;
                              return SizedBox(
                                width: cardWidth,
                                child: WishlistCard(
                                  wishlist: widget.wishlist,
                                  productId: pid,
                                  builder: (favourited, toggle) =>
                                      StoreProductCard(
                                        product: p,
                                        style: IconProductCardStyle.compact,
                                        heroScope: scope,
                                        wishlisted: favourited,
                                        onWishlist: toggle,
                                        onTap: () =>
                                            widget.onProductTap(p, scope),
                                      ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ],
                if (dotCount > 1) ...[
                  const SizedBox(height: IconSpace.md),
                  Center(
                    child: AnimatedPageIndicator(
                      count: dotCount,
                      page: _page,
                      active: IconPalette.accent,
                      inactive: AppColors.white.withValues(alpha: 0.28),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
