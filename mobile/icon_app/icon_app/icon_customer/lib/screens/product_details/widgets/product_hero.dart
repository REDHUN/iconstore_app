import 'package:flutter/material.dart';

import '../../../common/widgets/animations/animated_page_indicator.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The product photographs, with the saving badge and the frame counter.
///
/// The gallery is given to it rather than worked out here. Which photographs
/// belong to the phone as currently configured is a question about the
/// catalogue — variant images, then colour images, then the product's own — and
/// it is answered once in the view model, where it can be tested without
/// pumping a widget. This widget's job is to show what it is handed, which is
/// also why a change of colour is visible: the list it receives changes.
/// ─────────────────────────────────────────────────────────────────────────────
class ProductHero extends StatefulWidget {
  /// The photographs to page through, best first.
  final List<String> urls;

  /// Per cent off the MRP; the badge is hidden at zero.
  final int savingPct;

  /// Shared with the card that opened this page.
  final Object? heroTag;

  const ProductHero({
    super.key,
    required this.urls,
    required this.savingPct,
    this.heroTag,
  });

  @override
  State<ProductHero> createState() => _ProductHeroState();
}

class _ProductHeroState extends State<ProductHero> {
  final PageController _page = PageController();
  double _position = 0;

  @override
  void initState() {
    super.initState();
    _page.addListener(_onScroll);
  }

  void _onScroll() {
    final p = _page.page;
    if (p != null && mounted) setState(() => _position = p);
  }

  @override
  void didUpdateWidget(covariant ProductHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A different set of photographs is a different phone as far as the
    // gallery is concerned: starting on frame three of the black one's set
    // because that is where the white one was left off makes no sense.
    if (!identical(oldWidget.urls, widget.urls) &&
        oldWidget.urls.join('|') != widget.urls.join('|')) {
      _position = 0;
      if (_page.hasClients) _page.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _page.removeListener(_onScroll);
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final urls = widget.urls;
    final count = urls.length;
    final tag = widget.heroTag;
    final frame = _position.round().clamp(0, count == 0 ? 0 : count - 1);

    Widget photo(int i) {
      final image = AppImagePanel(
        url: urls[i],
        // The frame is one panel; each page inside it must not draw its own
        // edge, or swiping shows a border sliding past a border.
        bordered: false,
        radius: AppRadius.hero,
      );
      return i == 0 && tag != null ? Hero(tag: tag, child: image) : image;
    }

    return Column(
      children: [
        AppCard(
          padding: EdgeInsets.zero,
          radius: AppRadius.hero,
          color: colors.surfaceMuted,
          child: AspectRatio(
            aspectRatio: 1,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (count == 0)
                  AppImagePanel(
                    url: null,
                    bordered: false,
                    radius: AppRadius.hero,
                  )
                else if (count == 1)
                  photo(0)
                else
                  PageView.builder(
                    key: ValueKey(urls.join('|')),
                    controller: _page,
                    itemCount: count,
                    itemBuilder: (_, i) => photo(i),
                  ),
                if (widget.savingPct > 0)
                  Positioned(
                    top: AppSpacing.s12,
                    left: AppSpacing.s12,
                    child: _Badge(
                      label: '${widget.savingPct}% off',
                      background: colors.surfaceInverse,
                      foreground: colors.textOnInverse,
                      style: text.badge,
                    ),
                  ),
                if (count > 1)
                  Positioned(
                    right: AppSpacing.s12,
                    bottom: AppSpacing.s12,
                    child: Semantics(
                      label: 'Photo ${frame + 1} of $count',
                      child: ExcludeSemantics(
                        child: _Badge(
                          label: '${frame + 1} / $count',
                          background: colors.surface,
                          foreground: colors.textSecondary,
                          style: text.caption,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (count > 1) ...[
          const SizedBox(height: AppSpacing.s12),
          AnimatedPageIndicator(
            count: count,
            page: _position,
            active: colors.textPrimary,
            inactive: colors.border,
          ),
        ],
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  final TextStyle style;

  const _Badge({
    required this.label,
    required this.background,
    required this.foreground,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s8,
        vertical: AppSpacing.s4,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.chipR,
      ),
      child: Text(label, style: style.copyWith(color: foreground)),
    );
  }
}
