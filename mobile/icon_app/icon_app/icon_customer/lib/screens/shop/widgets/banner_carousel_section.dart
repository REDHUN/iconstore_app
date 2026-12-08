import 'dart:async';

import 'package:flutter/material.dart';

import '../../../common/widgets/animations/animated_page_indicator.dart';
import '../../../common/widgets/common.dart' show NetImage;
import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../core/colors/app_colors.dart';
import '../../../core/design.dart';
import '../../../core/motion.dart';
import '../models/home_layout_model.dart';

/// Lifecycle-aware banner carousel driven by section config and banner items.
///
/// Auto-scrolling pauses when the app moves out of [AppLifecycleState.resumed]
/// or when the user touches the carousel.
class BannerCarouselSection extends StatefulWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  const BannerCarouselSection({
    super.key,
    required this.section,
    required this.onAction,
  });

  @override
  State<BannerCarouselSection> createState() => _BannerCarouselSectionState();
}

class _BannerCarouselSectionState extends State<BannerCarouselSection>
    with WidgetsBindingObserver {
  static const _slideDuration = Duration(milliseconds: 420);

  final PageController _page = PageController();
  Timer? _timer;
  double _position = 0;
  bool _appActive = true;

  List<Map<String, dynamic>> get _banners => widget.section.items;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _page.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _arm();
  }

  @override
  void didUpdateWidget(covariant BannerCarouselSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.section.items.length != _banners.length ||
        oldWidget.section.config.autoScroll !=
            widget.section.config.autoScroll ||
        oldWidget.section.config.intervalSeconds !=
            widget.section.config.intervalSeconds) {
      if (_position >= _banners.length && _page.hasClients) {
        _page.jumpToPage(0);
      }
      _arm();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (_appActive == active) return;
    _appActive = active;
    if (active) {
      _arm();
    } else {
      _timer?.cancel();
    }
  }

  void _onScroll() {
    final p = _page.page;
    if (p != null && mounted) setState(() => _position = p);
  }

  void _arm() {
    _timer?.cancel();
    if (!_appActive ||
        !widget.section.config.autoScroll ||
        _banners.length < 2 ||
        !mounted ||
        reducedMotion(context)) {
      return;
    }
    final interval = Duration(
      seconds: widget.section.config.intervalSeconds.clamp(2, 60),
    );
    _timer = Timer.periodic(interval, (_) {
      if (!mounted || !_page.hasClients || !_appActive) return;
      _page.animateToPage(
        (_position.round() + 1) % _banners.length,
        duration: _slideDuration,
        curve: Motion.move,
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _page.removeListener(_onScroll);
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_banners.isEmpty) return const SizedBox.shrink();
    final d = IconDesign.of(context);
    final cfg = widget.section.config;
    final aspect = cfg.aspectRatio.clamp(1.2, 4.0);
    final hPad = cfg.paddingHorizontal;
    final width = MediaQuery.sizeOf(context).width - hPad * 2;
    final height = (width / aspect).clamp(136.0, 260.0);
    final radius = BorderRadius.circular(cfg.borderRadius);

    return Column(
      children: [
        SizedBox(
          height: height,
          child: Listener(
            onPointerDown: (_) => _timer?.cancel(),
            onPointerUp: (_) => _arm(),
            onPointerCancel: (_) => _arm(),
            child: PageView.builder(
              controller: _page,
              itemCount: _banners.length,
              itemBuilder: (_, i) {
                final b = _banners[i];
                final action = b['action'] is Map
                    ? NavActionModel.fromJson(b['action'])
                    : _legacyBannerAction(b);
                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                  child: _DynamicBannerCard(
                    banner: b,
                    radius: radius,
                    onTap: () => widget.onAction(action),
                  ),
                );
              },
            ),
          ),
        ),
        if (_banners.length > 1) ...[
          const SizedBox(height: IconSpace.md),
          AnimatedPageIndicator(
            count: _banners.length,
            page: _position,
            active: d.primary,
            inactive: d.border,
          ),
        ],
      ],
    );
  }

  NavActionModel _legacyBannerAction(Map<String, dynamic> b) {
    final type = '${b['action'] ?? 'products'}';
    return NavActionModel(
      type: type,
      targetId: (b['category_id'] ?? b['brand_id'] ?? b['product_id']) as int?,
      title: b['headline']?.toString(),
      url: b['url']?.toString(),
    );
  }
}

class _DynamicBannerCard extends StatelessWidget {
  final Map<String, dynamic> banner;
  final BorderRadius radius;
  final VoidCallback onTap;

  const _DynamicBannerCard({
    required this.banner,
    required this.radius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final image = (banner['image_url'] ?? banner['image']) as String?;
    final hasImage = image != null && image.isNotEmpty;
    final imageOnly = '${banner['type'] ?? 'content'}' == 'image';

    if (imageOnly) {
      return IconPressable(
        child: Material(
          color: d.imageBackground,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: hasImage
                ? NetImage(
                    image,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    bleed: true,
                  )
                : const SizedBox.expand(),
          ),
        ),
      );
    }

    final start = iconHexColor(banner['bg_color'], d.primary);
    final end = iconHexColor(banner['bg_color_end'], start);
    final fg = iconHexColor(banner['text_color'], AppColors.white);
    final badge = '${banner['badge'] ?? ''}'.trim();
    final headline = '${banner['headline'] ?? ''}'.trim();
    final subtitle = '${banner['subtitle'] ?? ''}'.trim();
    final cta = '${banner['cta_label'] ?? 'Shop now'}'.trim();

    return IconPressable(
      child: Material(
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            color: start == end ? start : null,
            gradient: start == end
                ? null
                : LinearGradient(
                    colors: [start, end],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                if (hasImage)
                  Positioned(
                    right: 4,
                    top: 8,
                    bottom: 8,
                    width: 126,
                    child: LayoutBuilder(
                      builder: (_, c) => NetImage(image, height: c.maxHeight),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    IconSpace.lg,
                    IconSpace.lg,
                    hasImage ? 136 : IconSpace.lg,
                    IconSpace.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (badge.isNotEmpty) ...[
                              IconBadge.accent(badge),
                              const SizedBox(height: IconSpace.xs + 2),
                            ],
                            if (headline.isNotEmpty)
                              Flexible(
                                child: Text(
                                  headline,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: IconType.page.copyWith(
                                    color: fg,
                                    fontSize: 20,
                                    height: 1.18,
                                  ),
                                ),
                              ),
                            if (subtitle.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: IconType.caption.copyWith(
                                  color: fg.withValues(alpha: 0.86),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: IconSpace.sm),
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 7, 11, 7),
                        decoration: BoxDecoration(
                          color: IconPalette.accent,
                          borderRadius: BorderRadius.circular(IconRadius.pill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                cta.isEmpty ? 'Shop now' : cta,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: IconType.button.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: IconPalette.onAccent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: IconPalette.onAccent,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
