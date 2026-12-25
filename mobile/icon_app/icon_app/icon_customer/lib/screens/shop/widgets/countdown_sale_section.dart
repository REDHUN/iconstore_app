import 'dart:async';

import 'package:flutter/material.dart';

import '../../../state/wishlist_controller.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';
import 'wishlist_card.dart';

/// Today's deals: a black Flash Sale strip with a live countdown, over a grid
/// of the phones in the campaign.
///
/// The clock is synchronised to the server, and the section hides itself once
/// the campaign has run out, so a cached layout can never show an expired sale.
///
/// The strip is [AppColors.surfaceInverse] rather than a colour the campaign
/// names. A campaign that can send its own background can send one that fails
/// contrast against the white page or clashes with the bronze, and the result
/// is not re-themeable — the strip has to follow the palette like everything
/// else.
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

  /// The clock, as the boxes that show it.
  ///
  /// Days lead only while there are days left, and then the row is four boxes
  /// wide rather than three — which is why the strip lays the boxes out from
  /// the right and lets the campaign's name take the slack.
  List<String> _countdownParts(Duration d) {
    final hours = d.inHours.remainder(24).toString().padLeft(2, '0');
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return [
      if (d.inDays > 0) '${d.inDays}d',
      '${hours}h',
      '${mins}m',
      '${secs}s',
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

    final products = widget.section.products;
    if (products.isEmpty) return const SizedBox.shrink();

    final cfg = widget.section.config;
    final title = widget.section.title ?? camp?.name ?? "Today's deals";
    final scope = 'flash-${widget.section.id}';
    final count = products.length.clamp(0, cfg.limit);

    final width = MediaQuery.sizeOf(context).width;
    final tileWidth = (width - AppSpacing.page * 2 - AppSpacing.grid) / 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: title,
          actionLabel: cfg.viewAllLabel,
          onAction: cfg.showViewAll && widget.section.action.type != 'none'
              ? () => widget.onAction(widget.section.action)
              : null,
        ),
        const SizedBox(height: AppSpacing.heading),
        if (_endUtc != null) ...[
          Padding(
            padding: AppSpacing.pageH,
            child: _FlashStrip(
              // The campaign's own name before the fallback: a store running
              // "Republic Day Sale" should not have its bar say "Flash Sale".
              label: camp?.discountLabel ?? camp?.name ?? 'Flash Sale',
              parts: _countdownParts(_remaining),
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
        ],
        Padding(
          padding: AppSpacing.pageH,
          child: GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: count,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: AppSpacing.grid,
              crossAxisSpacing: AppSpacing.grid,
              mainAxisExtent: ProductCard.extentFor(context, tileWidth),
            ),
            itemBuilder: (_, i) {
              final p = products[i];
              final pid = p['id'] as int? ?? 0;
              return WishlistCard(
                wishlist: widget.wishlist,
                productId: pid,
                builder: (favourited, onChanged) => ProductCard(
                  product: p,
                  saved: favourited,
                  onSavedChanged: onChanged,
                  onTap: () => widget.onProductTap(p, scope),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The flash-sale bar: the campaign's name on a white pill, and the clock in
/// boxes along the right.
///
/// The name sits on a pill rather than directly on the orange because the bar
/// carries two different kinds of thing — a label that does not change and a
/// number that changes every second — and they have to be told apart at a
/// glance. The pill holds the one that stays put; the boxes hold the one that
/// moves.
class _FlashStrip extends StatelessWidget {
  final String label;
  final List<String> parts;

  const _FlashStrip({required this.label, required this.parts});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    return Semantics(
      liveRegion: true,
      label: '$label, ends in ${parts.join(' ')}',
      excludeSemantics: true,
      child: Container(
        height: AppSize.control,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
        decoration: BoxDecoration(
          // Light to deep, left to right, in the two oranges the palette
          // already owns: the brighter one is the inverse accent, picked to
          // carry on a dark ground, and the deeper one is the accent itself.
          gradient: LinearGradient(
            colors: [colors.accentSoft, colors.accent],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: AppRadius.buttonR,
        ),
        child: Row(
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s8 + 2,
                  vertical: AppSpacing.s4 + 1,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: AppRadius.chipR,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bolt_rounded,
                      size: AppSize.iconSm,
                      color: colors.accent,
                    ),
                    const SizedBox(width: AppSpacing.s4),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.caption.copyWith(
                          color: colors.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Text(
              'Ends in',
              maxLines: 1,
              style: text.caption.copyWith(color: colors.onAccent),
            ),
            const SizedBox(width: AppSpacing.s4 + 2),
            for (final value in parts) ...[
              const SizedBox(width: AppSpacing.s4),
              _ClockBox(value: value),
            ],
          ],
        ),
      ),
    );
  }
}

/// One segment of the clock.
///
/// Tabular figures, so the box does not breathe in and out as the seconds run
/// from 11 to 10 — a bar that twitches once a second is the thing a shopper
/// notices instead of the sale.
class _ClockBox extends StatelessWidget {
  final String value;

  const _ClockBox({required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s4 + 2,
        vertical: AppSpacing.s4,
      ),
      decoration: BoxDecoration(
        // A darkening of whatever orange is under it, not a colour of its
        // own: the strip is a gradient, and a flat fill would read as a patch
        // at one end of it and as a block at the other.
        color: colors.textPrimary.withValues(alpha: 0.28),
        borderRadius: AppRadius.smallR,
      ),
      child: Text(
        value,
        style: context.text.caption.copyWith(
          color: colors.onAccent,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
