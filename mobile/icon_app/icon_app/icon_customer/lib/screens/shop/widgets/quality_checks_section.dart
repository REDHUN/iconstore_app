import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';
import '../models/home_layout_model.dart';

/// The checks block: a phone on navy with a point on each part we test, the
/// same parts as tabs under it, and one sentence about the part that is chosen.
///
/// A point and its tab are one choice drawn twice, so there is one index and
/// both read it. The points are for the eye only: a screen reader is given the
/// tabs, which name what the points merely mark.
///
/// Every word and every point is the server's. An item with no point still has
/// its tab, and a section with no picture has no points.
class QualityChecksSection extends StatefulWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  const QualityChecksSection({
    super.key,
    required this.section,
    required this.onAction,
  });

  /// The checks of [section] that have something to say.
  static List<QualityCheck> checksOf(HomeSectionModel section) {
    final points = section.config.raw['points'];
    return [
      for (final (i, item) in section.items.indexed)
        if (_words(item['title']).isNotEmpty)
          (
            title: _words(item['title']),
            sentence: _words(item['subtitle']),
            point: points is List && i < points.length
                ? _point(points[i])
                : null,
          ),
    ];
  }

  static String _words(Object? value) =>
      value == null || value == false ? '' : '$value'.trim();

  /// `[0.22, 0.14]`: the share of the picture across, then down.
  static Offset? _point(Object? raw) {
    if (raw is! List || raw.length < 2) return null;
    final [x, y, ...] = raw;
    if (x is! num || y is! num) return null;
    if (x < 0 || x > 1 || y < 0 || y > 1) return null;
    return Offset(x.toDouble(), y.toDouble());
  }

  @override
  State<QualityChecksSection> createState() => _QualityChecksSectionState();
}

typedef QualityCheck = ({String title, String sentence, Offset? point});

class _QualityChecksSectionState extends State<QualityChecksSection> {
  int _chosen = 0;

  void _choose(int index) => setState(() => _chosen = index);

  @override
  Widget build(BuildContext context) {
    final checks = QualityChecksSection.checksOf(widget.section);
    if (checks.isEmpty) return const SizedBox.shrink();

    final cfg = widget.section.config;
    final ground = AppHome.ground(
      context.colors,
      from: cfg.bgColor,
      to: cfg.bgColorEnd,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: ground,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.sheet)),
      ),
      child: InverseColors(
        ground: ground.colors.first,
        child: Builder(builder: (context) => _content(context, checks)),
      ),
    );
  }

  Widget _content(BuildContext context, List<QualityCheck> checks) {
    final section = widget.section;
    final text = context.text;
    // A refresh can bring back fewer checks than there were.
    final chosen = _chosen.clamp(0, checks.length - 1);
    final title = section.config.showHeader ? section.title ?? '' : '';
    final subtitle = section.config.showHeader ? section.subtitle ?? '' : '';
    final button = section.config.ctaLabel;

    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.s32,
        bottom: AppSpacing.s24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title.isNotEmpty)
            Padding(
              padding: AppSpacing.pageH,
              child: Semantics(
                header: true,
                child: Text(title, style: text.flowTitle),
              ),
            ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s8),
            Padding(
              padding: AppSpacing.pageH,
              child: Text(subtitle, style: text.bodySmall),
            ),
          ],
          if ((section.imageUrl ?? '').isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s16),
            _Phone(
              image: section.imageUrl!,
              checks: checks,
              chosen: chosen,
              onChosen: _choose,
            ),
          ],
          const SizedBox(height: AppSpacing.s8),
          _CheckTabs(
            labels: [for (final c in checks) c.title],
            chosen: chosen,
            onChosen: _choose,
          ),
          const SizedBox(height: AppSpacing.s16),
          Padding(
            padding: AppSpacing.pageH,
            // All of them are laid out and one is shown, so the block is as
            // tall as its longest sentence and the page under it never moves.
            child: Stack(
              children: [
                for (var i = 0; i < checks.length; i++)
                  ExcludeSemantics(
                    excluding: i != chosen,
                    child: AnimatedOpacity(
                      opacity: i == chosen ? 1 : 0,
                      duration: AppMotion.of(context, AppMotion.standard),
                      child: Semantics(
                        liveRegion: i == chosen,
                        child: Text(
                          checks[i].sentence,
                          style: text.bodySmall.copyWith(
                            color: context.colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Words with nowhere to go are not a button.
          if (button != null && section.action.type != 'none') ...[
            const SizedBox(height: AppSpacing.s24),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: AppSpacing.pageH,
                child: PillButton(
                  label: button,
                  onTap: () => widget.onAction(section.action),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The phone on its light, with the points over it.
class _Phone extends StatelessWidget {
  final String image;
  final List<QualityCheck> checks;
  final int chosen;
  final ValueChanged<int> onChosen;

  const _Phone({
    required this.image,
    required this.checks,
    required this.chosen,
    required this.onChosen,
  });

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        const Positioned(
          width: AppHome.checksLight,
          height: AppHome.checksLight,
          child: SoftGlow(light: GlowLight.tealDark, child: SizedBox.expand()),
        ),
        SizedBox.fromSize(
          size: AppHome.checksPhone,
          child: TilePicture(
            image,
            fallback: Center(
              child: AppIcon(
                AppGlyph.phone,
                size: AppSize.control,
                color: context.colors.borderStrong,
              ),
            ),
            overlay: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final (i, check) in checks.indexed)
                  if (check.point case final point?)
                    Positioned(
                      left:
                          AppHome.checksPhone.width * point.dx -
                          AppSize.minTap / 2,
                      top:
                          AppHome.checksPhone.height * point.dy -
                          AppSize.minTap / 2,
                      child: _Point(
                        key: ValueKey('point $i'),
                        chosen: i == chosen,
                        onTap: () => onChosen(i),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _Point extends StatelessWidget {
  final bool chosen;
  final VoidCallback onTap;

  const _Point({super.key, required this.chosen, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ink = chosen ? colors.accent : colors.textPrimary;
    final halo = chosen ? AppHome.checksHaloOn : AppHome.checksHalo;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox.square(
        dimension: AppSize.minTap,
        child: Center(
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.standard),
            curve: AppMotion.curve,
            width: halo,
            height: halo,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppHome.halo(ink),
              shape: BoxShape.circle,
            ),
            child: AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.standard),
              curve: AppMotion.curve,
              width: AppHome.checksDot,
              height: AppHome.checksDot,
              decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
            ),
          ),
        ),
      ),
    );
  }
}

/// The checks as tabs: equal columns, with an orange line under the chosen one.
///
/// Six checks, or large type, need more than the screen is wide. The columns
/// then keep the size of their words and the row scrolls, and choosing a point
/// brings its tab into view.
class _CheckTabs extends StatefulWidget {
  final List<String> labels;
  final int chosen;
  final ValueChanged<int> onChosen;

  const _CheckTabs({
    required this.labels,
    required this.chosen,
    required this.onChosen,
  });

  @override
  State<_CheckTabs> createState() => _CheckTabsState();
}

class _CheckTabsState extends State<_CheckTabs> {
  final _scroll = ScrollController();
  double _column = 0;

  @override
  void didUpdateWidget(_CheckTabs old) {
    super.didUpdateWidget(old);
    if (old.chosen != widget.chosen) _show();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _show() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    final middle =
        _column * (widget.chosen + 0.5) +
        AppSpacing.page -
        position.viewportDimension / 2;
    final to = middle.clamp(0.0, position.maxScrollExtent);
    final time = AppMotion.of(context, AppMotion.standard);
    if (time == Duration.zero) {
      position.jumpTo(to);
    } else {
      position.animateTo(to, duration: time, curve: AppMotion.curve);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = context.text.label;
    final scaler = MediaQuery.textScalerOf(context);
    final widest = widget.labels.fold(
      0.0,
      (w, label) => math.max(w, labelWidth(context, label, style, scaler)),
    );
    final height = math.max(
      AppSize.minTap,
      scaler.scale(style.fontSize!) * style.height! + AppSpacing.s24,
    );

    return LayoutBuilder(
      builder: (context, box) {
        final room = box.maxWidth - AppSpacing.page * 2;
        _column = math.max(
          room / widget.labels.length,
          widest.ceilToDouble() + AppSpacing.s8 * 2,
        );
        return SingleChildScrollView(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          padding: AppSpacing.pageH,
          child: Container(
            width: _column * widget.labels.length,
            height: height,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: AppMasthead.rule(colors.textPrimary),
                  width: AppSize.hairline,
                ),
              ),
            ),
            child: Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < widget.labels.length; i++)
                      SizedBox(
                        width: _column,
                        child: _tab(context, i, i == widget.chosen),
                      ),
                  ],
                ),
                AnimatedPositioned(
                  duration: AppMotion.of(context, AppMotion.standard),
                  curve: AppMotion.curve,
                  left: _column * widget.chosen,
                  width: _column,
                  bottom: 0,
                  height: AppMasthead.underline,
                  child: ColoredBox(color: colors.accent),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tab(BuildContext context, int index, bool chosen) {
    final colors = context.colors;
    void choose() => widget.onChosen(index);
    return Semantics(
      button: true,
      selected: chosen,
      label: widget.labels[index],
      onTap: choose,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: choose,
          child: Center(
            child: Text(
              widget.labels[index],
              maxLines: 1,
              softWrap: false,
              style: context.text.label.copyWith(
                color: chosen ? colors.textPrimary : colors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
