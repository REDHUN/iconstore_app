import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../product_details_view_model.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The product photographs on the navy stage, and the line that says what they
/// show.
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
        NavySheetScaffold.barHeightOf(context) -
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
                AppSpacing.s16,
                AppSpacing.page,
                AppSpacing.s16,
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.s12,
                runSpacing: AppSpacing.s8,
                children: [
                  if (widget.shownIn case final line?)
                    Text(line, style: context.text.caption),
                  if (count > 1) _Counter(at: _index + 1, of: count),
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
/// A cut-out floats on the navy with its own shadow. Any other photograph
/// brings a background with it, so it is given a white card to belong to:
/// there is never a bare white box on the navy.
class _StagePhoto extends StatelessWidget {
  final ProductPhoto photo;

  const _StagePhoto(this.photo);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget picture({Color? ink, bool words = true}) => TilePicture(
      photo.url,
      // Fixed, because the photo grows and shrinks on its way to and from the
      // card that opened the page, and would be decoded afresh at every step.
      decodeWidth: AppProduct.photo.width,
      placeholder: words ? _Glyph(ink: ink) : null,
      fallback: words ? _NoPhoto(ink: ink) : null,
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
    // On the stage the roles are swapped round: the page's white is
    // [AppColors.surfaceInverse] and its dark ink is [AppColors.textOnInverse].
    return Container(
      key: const ValueKey('photo card'),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: colors.surfaceInverse,
        borderRadius: AppRadius.heroCardR,
      ),
      child: picture(ink: colors.textOnInverse),
    );
  }
}

class _Glyph extends StatelessWidget {
  final Color? ink;

  const _Glyph({this.ink});

  @override
  Widget build(BuildContext context) => Center(
    child: AppIcon(
      AppGlyph.phone,
      size: AppSize.control,
      color: AppHome.halo(ink ?? context.colors.textPrimary),
    ),
  );
}

/// A phone the catalogue has no picture of yet, or one that will not load.
class _NoPhoto extends StatelessWidget {
  final Color? ink;

  const _NoPhoto({this.ink});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      _Glyph(ink: ink),
      const SizedBox(height: AppSpacing.s12),
      Text(
        'Image coming soon',
        textAlign: TextAlign.center,
        style: context.text.caption.copyWith(color: ink),
      ),
    ],
  );
}

/// "2 / 5".
class _Counter extends StatelessWidget {
  final int at;
  final int of;

  const _Counter({required this.at, required this.of});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Photo $at of $of',
    child: ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s8,
          vertical: AppSpacing.s4 / 2,
        ),
        decoration: BoxDecoration(
          color: context.colors.surfaceSelected,
          borderRadius: AppRadius.chipR,
        ),
        child: Text(
          '$at / $of',
          style: context.text.caption.copyWith(
            color: context.colors.textPrimary,
          ),
        ),
      ),
    ),
  );
}
