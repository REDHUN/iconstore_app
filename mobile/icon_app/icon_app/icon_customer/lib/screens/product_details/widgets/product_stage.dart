import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../product_details_view_model.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The product photographs on the light stage, a small copy of each to choose
/// from, and the line that says what they show.
///
/// The gallery is given to it rather than worked out here. Which photographs
/// belong to the phone as currently configured is a question about the
/// catalogue — variant images, then colour images, then the product's own — and
/// it is answered once in the view model, where it can be tested without
/// pumping a widget. This widget's job is to show what it is handed, which is
/// also why a change of colour is visible: the list it receives changes.
///
/// It is the same height with one photo, with nine and with none, so nothing
/// below it moves when the colour changes.
/// ─────────────────────────────────────────────────────────────────────────────
class ProductStage extends StatefulWidget {
  /// The photographs to page through, best first. Null while the phone is still
  /// being fetched: the stage is there, and nothing is said about photos yet.
  final List<ProductPhoto>? photos;

  /// What the photographs are of, for a screen reader.
  final String name;

  /// "Shown in White", when the photographs are not of the chosen colour.
  final String? shownIn;

  /// Shared with the card that opened this page.
  final Object? heroTag;

  const ProductStage({
    super.key,
    required this.photos,
    this.name = '',
    this.shownIn,
    this.heroTag,
  });

  @override
  State<ProductStage> createState() => _ProductStageState();
}

class _ProductStageState extends State<ProductStage> {
  final PageController _page = PageController();
  int _index = 0;

  static String _setOf(List<ProductPhoto>? photos) =>
      [for (final p in photos ?? const <ProductPhoto>[]) p.url].join('|');

  @override
  void didUpdateWidget(covariant ProductStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A different set of photographs is a different phone as far as the
    // gallery is concerned: starting on frame three of the black one's set
    // because that is where the white one was left off makes no sense.
    if (_setOf(oldWidget.photos) != _setOf(widget.photos)) {
      _index = 0;
      if (_page.hasClients) _page.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _show(int i) {
    if (!_page.hasClients || i == _index) return;
    if (context.reducedMotion) {
      _page.jumpToPage(i);
    } else {
      _page.animateToPage(
        i,
        duration: AppMotion.standard,
        curve: AppMotion.curveMove,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    final count = photos?.length ?? 0;
    final tag = widget.heroTag;

    Widget photo(int i) {
      final shot = _StagePhoto(photos![i]);
      return Center(
        child: SizedBox.fromSize(
          size: AppProduct.photo,
          child: Semantics(
            image: true,
            label: 'Photo of ${widget.name}',
            child: i == 0 && tag != null ? Hero(tag: tag, child: shot) : shot,
          ),
        ),
      );
    }

    final lead =
        AppProduct.stage -
        AppMasthead.sheetOverlap -
        MediaQuery.paddingOf(context).top -
        SheetScaffold.barHeightOf(context) -
        AppProduct.photo.height -
        AppProduct.stageFoot;

    return Column(
      children: [
        SizedBox(height: math.max(lead, AppProduct.stageLead)),
        SizedBox(
          height: AppProduct.photo.height,
          child: photos == null
              ? null
              : count == 0
              ? const _NoPhoto()
              : PageView.builder(
                  key: ValueKey(_setOf(photos)),
                  controller: _page,
                  // The shadow falls below the photo's own box.
                  clipBehavior: Clip.none,
                  physics: count == 1
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  itemCount: count,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) => photo(i),
                ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppProduct.stageFoot),
          child: Center(
            heightFactor: 1,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.s8,
                AppSpacing.page,
                AppSpacing.s16,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpacing.s12,
                children: [
                  if (widget.shownIn case final line?)
                    Flexible(child: Text(line, style: context.text.caption)),
                  if (count > 1)
                    Flexible(
                      flex: 2,
                      child: _Thumbs(
                        photos: photos!,
                        index: _index,
                        onTap: _show,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One photograph.
///
/// A cut-out floats on the stage with its own shadow. Any other photograph
/// brings a background with it, so it is given a white card to belong to:
/// there is never a bare white box on the blue.
class _StagePhoto extends StatelessWidget {
  final ProductPhoto photo;

  const _StagePhoto(this.photo);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget picture({bool words = true}) => TilePicture(
      photo.large ?? photo.url,
      // Fixed, because the photo grows and shrinks on its way to and from the
      // card that opened the page, and would be decoded afresh at every step.
      decodeWidth: AppProduct.photo.width,
      placeholder: words ? const _Glyph() : null,
      fallback: words ? const _NoPhoto() : null,
    );

    if (photo.cutout) {
      return Stack(
        key: const ValueKey('cutout'),
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          Transform.translate(
            offset: AppProduct.shadeDrop,
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(
                sigmaX: AppProduct.shadeBlur,
                sigmaY: AppProduct.shadeBlur,
                tileMode: TileMode.decal,
              ),
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(
                  AppProduct.shade,
                  BlendMode.srcIn,
                ),
                child: picture(words: false),
              ),
            ),
          ),
          picture(),
        ],
      );
    }
    return Container(
      key: const ValueKey('photo card'),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.heroCardR,
      ),
      child: picture(),
    );
  }
}

class _Glyph extends StatelessWidget {
  const _Glyph();

  @override
  Widget build(BuildContext context) => Center(
    child: AppIcon(
      AppGlyph.phone,
      size: AppSize.control,
      color: AppHome.halo(context.colors.textPrimary),
    ),
  );
}

/// A phone the catalogue has no picture of yet, or one that will not load.
class _NoPhoto extends StatelessWidget {
  const _NoPhoto();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const _Glyph(),
      const SizedBox(height: AppSpacing.s12),
      Text(
        'Image coming soon',
        textAlign: TextAlign.center,
        style: context.text.caption,
      ),
    ],
  );
}

/// The photographs again, small, to go straight to one of them. The ring says
/// which is on show, and the row follows it when there are more than fit.
class _Thumbs extends StatefulWidget {
  final List<ProductPhoto> photos;
  final int index;
  final ValueChanged<int> onTap;

  const _Thumbs({
    required this.photos,
    required this.index,
    required this.onTap,
  });

  @override
  State<_Thumbs> createState() => _ThumbsState();
}

class _ThumbsState extends State<_Thumbs> {
  final ScrollController _row = ScrollController();

  @override
  void didUpdateWidget(covariant _Thumbs old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
    }
  }

  @override
  void dispose() {
    _row.dispose();
    super.dispose();
  }

  void _follow() {
    if (!mounted || !_row.hasClients) return;
    final position = _row.position;
    final middle =
        widget.index * (AppProduct.thumb + AppProduct.thumbGap) +
        AppProduct.thumb / 2;
    final to = (middle - position.viewportDimension / 2).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (to == position.pixels) return;
    if (context.reducedMotion) {
      _row.jumpTo(to);
    } else {
      _row.animateTo(
        to,
        duration: AppMotion.standard,
        curve: AppMotion.curveMove,
      );
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: _row,
    scrollDirection: Axis.horizontal,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppProduct.thumbGap,
      children: [
        for (final (i, photo) in widget.photos.indexed)
          _Thumb(
            photo: photo,
            label: 'Photo ${i + 1} of ${widget.photos.length}',
            selected: i == widget.index,
            onTap: () => widget.onTap(i),
          ),
      ],
    ),
  );
}

class _Thumb extends StatelessWidget {
  final ProductPhoto photo;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Thumb({
    required this.photo,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: selected,
      child: AppPressable(
        onTap: onTap,
        semanticLabel: label,
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.micro),
          curve: AppMotion.curve,
          width: AppProduct.thumb,
          height: AppProduct.thumb,
          padding: const EdgeInsets.all(AppSpacing.s4),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.buttonR,
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: AppRadius.buttonR,
            border: Border.all(
              color: selected
                  ? colors.accentSoft
                  : colors.accentSoft.withValues(alpha: 0),
              width: AppProduct.thumbRing,
            ),
          ),
          child: TilePicture(photo.url),
        ),
      ),
    );
  }
}
