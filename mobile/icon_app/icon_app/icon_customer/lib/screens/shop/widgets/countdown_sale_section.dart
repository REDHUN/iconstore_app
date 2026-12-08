import 'dart:async';

import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../common/widgets/design/icon_product.dart';
import '../../../common/widgets/store_product_widgets.dart';
import '../../../core/colors/app_colors.dart';
import '../../../core/design.dart';
import '../models/home_layout_model.dart';

/// Server-time-synchronized countdown flash sale section.
///
/// Automatically hides itself if the campaign expiration has passed so cached
/// layouts never display expired flash sales indefinitely.
class CountdownSaleSection extends StatefulWidget {
  final HomeSectionModel section;
  final Duration serverClockOffset;
  final bool Function(int productId) isWishlisted;
  final void Function(int productId, bool wishlisted) onWishlist;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;
  final ValueChanged<NavActionModel> onAction;

  const CountdownSaleSection({
    super.key,
    required this.section,
    required this.serverClockOffset,
    required this.isWishlisted,
    required this.onWishlist,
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
    _startTicker();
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

  void _startTicker() {
    _ticker?.cancel();
    if (_endUtc == null || _expired) return;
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
    super.dispose();
  }

  String _formatCountdown(Duration d) {
    final days = d.inDays;
    final hours = d.inHours.remainder(24).toString().padLeft(2, '0');
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (days > 0) return '${days}d ${hours}h ${mins}m';
    return '$hours:$mins:$secs';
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
    if (products.isEmpty && camp?.banner == null)
      return const SizedBox.shrink();

    final d = IconDesign.of(context);
    final cfg = widget.section.config;
    final bg = iconHexColor(camp?.bgColor ?? cfg.bgColor, d.primary);
    final fg = iconHexColor(camp?.textColor ?? cfg.textColor, AppColors.white);
    final badge = camp?.badgeText ?? cfg.badgeText ?? 'FLASH SALE';
    final title = widget.section.title ?? camp?.name ?? 'Flash Sale';
    final subtitle = widget.section.subtitle ?? camp?.discountLabel;
    final style = IconProductCardStyle.fromString(cfg.cardStyle);
    final scope = 'flash-${widget.section.id}';
    final productCount = products.length.clamp(0, cfg.limit);
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: cfg.paddingHorizontal),
      padding: const EdgeInsets.only(top: IconSpace.lg, bottom: IconSpace.sm),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(IconRadius.xxl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: IconSpace.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconBadge.accent(badge, icon: Icons.bolt_rounded),
                      const SizedBox(height: IconSpace.xs + 2),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: IconType.section.copyWith(color: fg),
                      ),
                      if (subtitle != null && subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: IconType.caption.copyWith(
                            color: fg.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (_endUtc != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.black26,
                      borderRadius: BorderRadius.circular(IconRadius.md),
                      border: Border.all(
                        color: AppColors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'ENDS IN',
                          style: IconType.badge.copyWith(
                            fontSize: 9,
                            color: IconPalette.accent,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          _formatCountdown(_remaining),
                          style: IconType.label.copyWith(
                            fontSize: 13.5,
                            color: AppColors.white,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (products.isNotEmpty) ...[
            const SizedBox(height: IconSpace.md),
            SizedBox(
              height:
                  IconProductCard.heightForStyle(style) +
                  (textScale - 1).clamp(0, 1) * 70,
              child: PageView.builder(
                itemCount: (productCount + 1) ~/ 2,
                itemBuilder: (_, page) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: IconSpace.sm),
                  child: Row(
                    children: [
                      for (var slot = 0; slot < 2; slot++) ...[
                        if (slot > 0) const SizedBox(width: IconSpace.grid),
                        Expanded(
                          child: page * 2 + slot < productCount
                              ? Builder(
                                  builder: (context) {
                                    final p = products[page * 2 + slot];
                                    final pid = p['id'] as int? ?? 0;
                                    return StoreProductCard(
                                      product: p,
                                      style: style,
                                      heroScope: scope,
                                      wishlisted: widget.isWishlisted(pid),
                                      onWishlist: (v) =>
                                          widget.onWishlist(pid, v),
                                      onTap: () =>
                                          widget.onProductTap(p, scope),
                                    );
                                  },
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (cfg.showViewAll && widget.section.action.type != 'none') ...[
            const SizedBox(height: IconSpace.sm),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: IconSpace.lg),
              child: TextButton(
                onPressed: () => widget.onAction(widget.section.action),
                style: TextButton.styleFrom(
                  foregroundColor: IconPalette.accent,
                  padding: const EdgeInsets.symmetric(horizontal: IconSpace.sm),
                  minimumSize: const Size.fromHeight(40),
                  alignment: Alignment.centerLeft,
                ),
                child: Row(
                  children: [
                    Text(cfg.viewAllLabel),
                    const Spacer(),
                    const Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
