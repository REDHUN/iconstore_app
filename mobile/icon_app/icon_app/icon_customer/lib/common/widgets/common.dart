import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../theme/theme.dart';
import '../../ui/components/components.dart';

// Two widgets that used to be declared here now live in the component
// library, where they are themed and golden-tested. They are re-exported so
// the screens that import this file keep working unchanged.
export '../../ui/components/search_field.dart' show SearchField;
export '../../ui/components/step_progress.dart' show StepProgress;
import 'animations/animated_empty_state.dart';
import 'shimmer.dart';

/// Tactile haptic feedback presets used across buttons, selections, and confirmations.
class AppHaptics {
  static void tap() => HapticFeedback.selectionClick();
  static void light() => HapticFeedback.lightImpact();
  static void success() => HapticFeedback.mediumImpact();
  static void error() => HapticFeedback.heavyImpact();
}

/// Subtle press-scale micro-interaction wrapper for cards and tiles.
class BouncyTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const BouncyTap({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.97,
  });

  @override
  State<BouncyTap> createState() => _BouncyTapState();
}

class _BouncyTapState extends State<BouncyTap> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed != v && mounted) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.onTap == null
            ? widget.child
            : GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onTap,
                child: widget.child,
              ),
      ),
    );
  }
}

void showMessage(BuildContext context, Object error, {bool success = false}) {
  if (success) {
    AppHaptics.success();
  } else {
    AppHaptics.error();
  }
  final text = error is ApiException ? error.message : error.toString();
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        // The failure branch used to come up in brand dark green, so
        // "Enter a valid 10 digit mobile number" looked exactly like
        // "Profile saved". Every call site that does not pass success
        // passes an error, a validation message or a failure, and the
        // branch already fires the error haptic -- so it gets the error
        // colour the palette has always defined.
        content: Text(text),
        backgroundColor: success
            ? context.colors.success
            : context.colors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Stylised phone silhouette, used while an image loads or when a model has none.
class PhoneMock extends StatelessWidget {
  final double height;

  /// A hairline, unless given.
  final Color? rim;
  const PhoneMock({super.key, required this.height, this.rim});

  @override
  Widget build(BuildContext context) {
    final w = height / 2;
    final r = height * 0.14;
    return Container(
      width: w,
      height: height,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(r),
        border: Border.all(
          color: rim ?? context.colors.borderHairline,
          width: 1.5,
        ),
      ),
      padding: EdgeInsets.all(height * 0.045),
      child: Center(
        child: Icon(
          Icons.smartphone_outlined,
          size: height * 0.34,
          color: context.colors.textDisabled,
        ),
      ),
    );
  }
}

class NetImage extends StatelessWidget {
  final String? url;
  final double height;
  final BoxFit fit;

  /// Full-bleed artwork (banners, hero images) that fills its card.
  ///
  /// The skeleton then runs edge to edge instead of being inset, and the
  /// fallback is a plain panel rather than a phone outline: a banner that
  /// fails to load should look like an empty card, not like a product.
  final bool bleed;

  const NetImage(
    this.url, {
    super.key,
    this.height = 110,
    this.fit = BoxFit.contain,
    this.bleed = false,
  });

  @override
  Widget build(BuildContext context) {
    // Loading: a quiet shimmer. Inset for product images so the card's own
    // panel still frames it; edge to edge for artwork that bleeds.
    final Widget skeleton = SizedBox(
      height: height,
      width: bleed ? double.infinity : null,
      child: Padding(
        padding: EdgeInsets.all(bleed ? 0 : 6),
        child: const ShimmerBox(
          width: double.infinity,
          height: double.infinity,
        ),
      ),
    );

    final Widget fallback = bleed
        ? SizedBox(
            height: height,
            width: double.infinity,
            child: ColoredBox(color: context.colors.surfaceSelected),
          )
        : SizedBox(
            height: height,
            child: LayoutBuilder(
              builder: (_, c) {
                final h = (c.maxHeight.isFinite ? c.maxHeight : 110.0) * 0.8;
                return Center(child: PhoneMock(height: h.clamp(24.0, 240.0)));
              },
            ),
          );

    if (url == null || url!.isEmpty) return fallback;
    final int? decodedHeight = height.isFinite && height > 0
        ? (height * MediaQuery.devicePixelRatioOf(context)).round().clamp(
            32,
            1600,
          )
        : null;
    return SizedBox(
      height: height,
      child: Image(
        image: ResizeImage.resizeIfNeeded(
          null,
          decodedHeight,
          CachedNetworkImageProvider(url!),
        ),
        fit: fit,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => fallback,
        loadingBuilder: (c, child, p) => p == null ? child : skeleton,
        // Decoding can finish a frame or two after the bytes arrive; fading
        // over the skeleton keeps the artwork from popping in.
        frameBuilder: (c, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded) return child;
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            child: frame == null
                ? KeyedSubtree(key: const ValueKey('skeleton'), child: skeleton)
                : KeyedSubtree(key: const ValueKey('image'), child: child),
          );
        },
      ),
    );
  }
}

/// Rounded off-white panel that frames a product image.
class ImagePanel extends StatelessWidget {
  final String? image;
  final double height;
  final Widget? badge;

  /// The tint behind every product photo, unless given.
  final Color? color;
  const ImagePanel({
    super.key,
    this.image,
    required this.height,
    this.badge,
    this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      color: color ?? context.colors.surfaceMuted,
      borderRadius: BorderRadius.circular(14),
    ),
    padding: const EdgeInsets.all(10),
    child: Stack(
      children: [
        Positioned.fill(child: NetImage(image, height: height - 20)),
        if (badge != null) Positioned(top: 0, left: 0, child: badge!),
      ],
    ),
  );
}

/// Dark pill with lime text, e.g. "72% off".
class DarkBadge extends StatelessWidget {
  final String text;
  final IconData? icon;
  const DarkBadge(this.text, {super.key, this.icon});

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: icon == null ? 8 : 10,
      vertical: icon == null ? 4 : 5,
    ),
    decoration: BoxDecoration(
      color: context.colors.actionPrimary,
      borderRadius: BorderRadius.circular(icon == null ? IconRadius.sm : 13),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            size: 14,
            color: context.colors.markOn(context.colors.actionPrimary),
          ),
          const SizedBox(width: 6),
        ],
        Text(
          text,
          style: TextStyle(
            color: context.colors.markOn(context.colors.actionPrimary),
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

/// 48px round white button with a hairline border (back, bell, bag...).
///
/// [tooltip] is required and not nullable. An icon on its own says nothing to a
/// screen reader, and four of these shipped with no name at all — a row of
/// unlabelled buttons announced only as "button". Requiring it here is what
/// stops that happening again: the compiler asks, rather than a later audit.
class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final int badge;
  final bool dot;
  final bool dark;
  const CircleIconButton(
    this.icon, {
    super.key,
    required this.tooltip,
    this.onTap,
    this.badge = 0,
    this.dot = false,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    final btn = Material(
      color: dark ? context.colors.blockWell : context.colors.surface,
      shape: CircleBorder(
        side: dark
            ? BorderSide.none
            : BorderSide(color: context.colors.borderHairline),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap == null
            ? null
            : () {
                AppHaptics.light();
                onTap!();
              },
        child: SizedBox(
          width: IconSize.minTap,
          height: IconSize.minTap,
          child: Icon(
            icon,
            size: 20,
            color: dark ? context.colors.textOnInverse : context.colors.mainInk,
          ),
        ),
      ),
    );
    // [tooltip] doubles as the accessibility label, which is why it is a
    // required non-nullable parameter: there is no sound default for the name
    // of a button whose only content is a glyph.
    final labelled = Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(message: tooltip, child: btn),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        labelled,
        if (badge > 0)
          Positioned(
            top: -2,
            right: -2,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Container(
                key: ValueKey(badge),
                constraints: const BoxConstraints(minWidth: 18),
                height: 18,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  color: context.colors.actionPrimary,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$badge',
                  style: TextStyle(
                    color: context.colors.markOn(context.colors.actionPrimary),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        if (dot)
          Positioned(
            top: 10,
            right: 11,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: context.colors.danger,
                shape: BoxShape.circle,
                border: Border.all(color: context.colors.surface, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

/// Large page title with optional back button, subtitle/eyebrow and trailing actions.
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? eyebrow;
  final bool back;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final Widget? bottom;

  /// A hairline under the whole header. On by default when there is a
  /// [bottom] — a step bar needs a line under it or it floats between the
  /// title and the content and belongs to neither.
  final bool? divider;

  /// The header of the exchange and sell flow: white on navy, with the page
  /// under it a white sheet. It ends with the gap the sheet's content needs, so
  /// the content below starts at nought.
  final bool navy;

  const PageHeader(
    this.title, {
    super.key,
    this.subtitle,
    this.eyebrow,
    this.back = false,
    this.onBack,
    this.actions = const [],
    this.bottom,
    this.divider,
    this.navy = false,
  });

  Widget _onNavy(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: AppPalette.transparent,
      systemNavigationBarColor: context.colors.surface,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: NavyHeader(
      top: MediaQuery.paddingOf(context).top,
      child: Builder(
        builder: (context) {
          final text = context.text;
          final canPop = back || onBack != null;
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              0,
              AppSpacing.s12,
              AppSpacing.page,
              AppSpacing.s32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    // The arrow stands on the gutter; the room it can be
                    // tapped in reaches past it.
                    if (canPop)
                      Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.s8),
                        child: AppPressable(
                          onTap: onBack ?? () => Navigator.maybePop(context),
                          semanticLabel: 'Back',
                          child: const SizedBox(
                            width: AppSize.minTap,
                            child: Center(child: AppIcon(AppGlyph.arrowLeft)),
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: AppSpacing.page),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (eyebrow != null)
                            Text(
                              eyebrow!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall,
                            ),
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textScaler: MediaQuery.textScalerOf(context)
                                  .clamp(
                                    maxScaleFactor: AppExchange.maxTitleScale,
                                  ),
                              style: text.flowTitle,
                            ),
                          ),
                          if (subtitle != null)
                            Text(subtitle!, style: text.bodySmall),
                        ],
                      ),
                    ),
                    for (final a in actions) ...[
                      const SizedBox(width: AppSpacing.s8),
                      a,
                    ],
                  ],
                ),
                if (bottom != null)
                  Padding(
                    padding: const EdgeInsets.only(
                      left: AppSpacing.page,
                      top: AppSpacing.s20,
                    ),
                    child: bottom,
                  ),
              ],
            ),
          );
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (navy) return _onNavy(context);
    final canPop = back || onBack != null;
    final colors = context.colors;
    final text = context.text;
    final ruled = divider ?? (bottom != null);

    return Container(
      decoration: ruled
          ? BoxDecoration(
              color: colors.pageGround,
              border: Border(
                bottom: BorderSide(
                  color: colors.borderHairline,
                  width: AppSize.hairline,
                ),
              ),
            )
          : null,
      child: SafeArea(
        bottom: false,
        child: Padding(
          // The screen gutter, not a wider one: the header used to sit
          // further in than the cards and grids beneath it, so the title and
          // the content it titled were on two different left edges.
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            canPop ? AppSpacing.s12 : AppSpacing.s24,
            AppSpacing.page,
            AppSpacing.s12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (canPop) ...[
                    IconCircleButton(
                      icon: Icons.arrow_back_rounded,
                      semanticLabel: 'Back',
                      onPressed: onBack ?? () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (eyebrow != null)
                          Text(
                            eyebrow!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall,
                          ),
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: canPop ? text.titleSmall : text.title,
                        ),
                        if (subtitle != null)
                          Text(subtitle!, style: text.bodySmall),
                      ],
                    ),
                  ),
                  for (final a in actions) ...[
                    const SizedBox(width: AppSpacing.s8),
                    a,
                  ],
                ],
              ),
              if (bottom != null) ...[
                const SizedBox(height: AppSpacing.s16),
                bottom!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Rounded pill used for filters (brand, series...). Dark when selected.
class Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const Pill(
    this.label, {
    super.key,
    this.selected = false,
    required this.onTap,
  });

  /// The pill is painted 36 high because that is the design, but a 36px target
  /// is below both platforms' minimum. The paint therefore sits centred inside
  /// a [IconSize.minTap]-high tap area, so the chip looks the same and the
  /// finger gets the 48dp Android asks for. Height is a floor, not a fixed
  /// size: at a large text scale the label grows the pill rather than clipping.
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: AppPalette.transparent,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          AppHaptics.tap();
          onTap();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: IconSize.minTap),
          child: Center(
            widthFactor: 1,
            // `alignment` makes a Container fill the width it is offered, and
            // [Wrap] offers its children the whole line — so without
            // [IntrinsicWidth] every chip grew to the full row and the Wrap
            // stacked them one per line. IntrinsicWidth pins the paint to the
            // label's own width; the alignment then only centres vertically
            // inside the 36dp minimum.
            child: IntrinsicWidth(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutCubic,
                constraints: const BoxConstraints(minHeight: 36),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: selected
                      ? context.colors.actionPrimary
                      : context.colors.surface,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: selected
                          ? context.colors.mainInk
                          : context.colors.borderHairline,
                    ),
                  ),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: selected
                        ? context.colors.onActionPrimary
                        : context.colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// FutureBuilder with loading / error+retry states.
class AsyncView<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(
    BuildContext context,
    T data,
    Future<void> Function() reload,
  )
  builder;
  final Widget? loading;
  const AsyncView({
    super.key,
    required this.load,
    required this.builder,
    this.loading,
  });

  @override
  State<AsyncView<T>> createState() => _AsyncViewState<T>();
}

class _AsyncViewState<T> extends State<AsyncView<T>> {
  late Future<T> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.load();
  }

  Future<void> _reload() async {
    final f = widget.load();
    setState(() {
      _future = f;
    });
    try {
      await f;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snap) {
        final Widget child;
        final String phase;
        if (snap.connectionState != ConnectionState.done) {
          phase = 'loading';
          child = widget.loading ?? const ShimmerList();
        } else if (snap.hasError) {
          phase = 'error';
          child = Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: context.colors.borderHairline),
                    ),
                    child: Icon(
                      Icons.cloud_off_outlined,
                      color: context.colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${snap.error}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.colors.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: 160,
                    child: OutlinedButton(
                      onPressed: () {
                        AppHaptics.light();
                        _reload();
                      },
                      child: const Text('Try again'),
                    ),
                  ),
                ],
              ),
            ),
          );
        } else {
          phase = 'data';
          child = widget.builder(context, snap.data as T, _reload);
        }
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [...previous, ?current],
          ),
          child: KeyedSubtree(key: ValueKey(phase), child: child),
        );
      },
    );
  }
}

/// A full-screen failure, with the illustration and the offline/server split
/// the design system defines.
///
/// This used to be a grey cloud glyph over the exception's `toString()`, which
/// made a dropped connection and a 500 look identical and read like the user
/// had done something wrong. It now forwards to [AnimatedErrorView], so the
/// ~16 screens that already call `ErrorView` get the illustrated state, and a
/// network failure gets copy the user can act on ("check your connection")
/// instead of a stack-trace fragment.
///
/// New code should prefer `IconErrorState` from the design system; this stays
/// as the name the older screens already use.
class ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  /// Shrinks the illustration for use inside a card, sheet or tab body.
  final bool compact;

  const ErrorView(
    this.error, {
    super.key,
    required this.onRetry,
    this.compact = false,
  });

  /// Whether [error] is a connectivity failure rather than a server failure.
  static bool isOffline(Object? error) =>
      error is ApiException && (error.code == 'network' || error.status == 0);

  @override
  Widget build(BuildContext context) {
    final offline = isOffline(error);
    return AnimatedErrorView(
      offline: offline,
      // The transport failing is not news to the user, so the exception text
      // is dropped there in favour of the design system's own copy. A server
      // error usually carries a message worth showing.
      message: offline ? null : '$error',
      compact: compact,
      onRetry: () {
        AppHaptics.light();
        onRetry();
      },
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsets padding;
  const SectionTitle(
    this.title, {
    super.key,
    this.action,
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(20, 28, 20, 14),
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: Text(title, style: context.iconType.section)),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              action!,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                decoration: TextDecoration.underline,
                decorationColor: context.colors.textPrimary,
              ),
            ),
          ),
      ],
    ),
  );
}

/// Small grey label above a group ("Your activity", "Choose your brand").
class GroupLabel extends StatelessWidget {
  final String text;
  const GroupLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: IconSpace.xs, bottom: IconSpace.sm),
    child: Text(
      text,
      style: context.iconType.label.copyWith(
        fontSize: 13,
        color: IconDesign.of(context).textSecondary,
      ),
    ),
  );
}

/// White rounded card holding [GroupTile] rows separated by hairlines.
class GroupCard extends StatelessWidget {
  final List<Widget> children;
  const GroupCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    return Container(
      decoration: BoxDecoration(
        color: d.card,
        borderRadius: BorderRadius.circular(IconRadius.xxl),
        border: Border.all(color: d.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: IconSpace.lg,
                endIndent: IconSpace.lg,
                color: d.divider,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class GroupTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Color? color;
  final bool chevron;
  const GroupTile(
    this.icon,
    this.title, {
    super.key,
    this.subtitle,
    this.onTap,
    this.color,
    this.chevron = true,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: context.colors.surfaceMuted,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color ?? context.colors.mainInk),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (chevron)
            Icon(
              Icons.chevron_right,
              size: 20,
              color: context.colors.textSecondary,
            ),
        ],
      ),
    ),
  );
}

class StatusChip extends StatelessWidget {
  final String state;
  final String? label;
  const StatusChip(this.state, this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (state) {
      'paid' ||
      'done' ||
      'ready' ||
      'sale' => (context.colors.successWash, context.colors.success),
      'cancel' => (context.colors.dangerWash, context.colors.danger),
      'scheduled' || 'inspected' || 'in_progress' || 'awaiting_payment' => (
        context.colors.warningWash,
        context.colors.warning,
      ),
      // Anything unmatched is an early, neutral state — draft, new, quoted.
      // It used to be a near-black pill with lime text, which made the least
      // important status the loudest thing in a list of records.
      _ => (context.colors.surfaceSelected, context.colors.mainInk),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: IconSpace.sm + 2,
        vertical: IconSpace.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(IconRadius.pill),
      ),
      child: Text(
        label ?? state,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: IconType.badge.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

class SelectTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  const SelectTile({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      decoration: ShapeDecoration(
        color: context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected
                ? context.colors.mainInk
                : context.colors.borderHairline,
            width: selected ? 2 : 1,
          ),
        ),
      ),
      child: Material(
        color: AppPalette.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            AppHaptics.tap();
            onTap();
          },
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: selected ? 13 : 14,
              vertical: selected ? 13 : 14,
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: selected
                          ? context.colors.actionPrimary
                          : context.colors.surfaceMuted,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      icon,
                      size: 18,
                      color: selected
                          ? context.colors.markOn(context.colors.actionPrimary)
                          : context.colors.mainInk,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            subtitle!,
                            style: TextStyle(
                              color: context.colors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Square check box used in multi-select rows.
class CheckBoxMark extends StatelessWidget {
  final bool checked;
  const CheckBoxMark(this.checked, {super.key});

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: checked ? 1.0 : 0.94,
    duration: const Duration(milliseconds: 140),
    curve: Curves.easeOutBack,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: checked ? context.colors.actionPrimary : context.colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: checked
            ? null
            : Border.all(color: context.colors.borderHairline, width: 1.5),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 140),
        transitionBuilder: (child, anim) =>
            ScaleTransition(scale: anim, child: child),
        child: checked
            ? Icon(
                Icons.check,
                key: const ValueKey(true),
                size: 16,
                color: context.colors.markOn(context.colors.actionPrimary),
              )
            : const SizedBox.shrink(key: ValueKey(false)),
      ),
    ),
  );
}

class PriceRow extends StatelessWidget {
  final String label;
  final num value;
  final bool bold;
  final Color? color;
  const PriceRow(
    this.label,
    this.value, {
    super.key,
    this.bold = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final style = (bold ? context.iconType.price : context.iconType.body)
        .copyWith(
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
          fontSize: bold ? 17 : 14,
          color: color ?? (bold ? d.textPrimary : d.textSecondary),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(inr(value), style: style),
        ],
      ),
    );
  }
}

/// White bar pinned to the bottom with a hairline top border.
class BottomAction extends StatelessWidget {
  final Widget child;

  /// Optional surface overrides, so a section can match its own chrome
  /// (the store uses the cream/forest palette). Null keeps the default
  /// white bar on the legacy hairline, as repair, sell and checkout use.
  final Color? background;
  final Color? borderColor;

  const BottomAction({
    super.key,
    required this.child,
    this.background,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.s12,
        AppSpacing.page,
        AppSpacing.s12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: background ?? colors.surface,
        border: Border(
          top: BorderSide(
            color: borderColor ?? colors.borderHairline,
            width: AppSize.hairline,
          ),
        ),
      ),
      child: child,
    );
  }
}

/// Bottom bar with a label/amount on the left and a primary button on the right.
class TotalBar extends StatelessWidget {
  final String label;
  final String amount;
  final String action;
  final VoidCallback? onPressed;

  /// Optional palette overrides. Left null, every one of these resolves from
  /// the active [IconDesign], which is what the store, cart and product page
  /// used to pass by hand — six hardcoded light-mode colours per call site,
  /// which is also why those bars stayed white in dark mode.
  final Color? accent;
  final Color? onAccent;
  final Color? labelColor;
  final Color? amountColor;
  final Color? background;
  final Color? borderColor;

  /// A third line under the amount — the product page states the saving
  /// here, so the bar carries the whole price story and not just the total.
  final String? note;
  final Color? noteColor;

  /// Optional glyph inside the action button.
  final IconData? actionIcon;

  const TotalBar({
    super.key,
    required this.label,
    required this.amount,
    required this.action,
    this.onPressed,
    this.accent,
    this.onAccent,
    this.labelColor,
    this.amountColor,
    this.background,
    this.borderColor,
    this.note,
    this.noteColor,
    this.actionIcon,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    return BottomAction(
      background: background,
      borderColor: borderColor,
      child: Row(
        children: [
          // Bounded, so a long total or a large text scale shortens the
          // figure rather than pushing the button off the bar.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 164),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label.isNotEmpty)
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.iconType.caption.copyWith(
                      fontSize: 12,
                      color: labelColor ?? d.textSecondary,
                    ),
                  ),
                Text(
                  amount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.iconType.price.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.4,
                    color: amountColor ?? d.textPrimary,
                  ),
                ),
                if (note != null && note!.isNotEmpty)
                  Text(
                    note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.iconType.caption.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: noteColor ?? d.success,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: IconSpace.lg - 2),
          Expanded(
            child: FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: accent ?? d.primary,
                foregroundColor: onAccent ?? d.onPrimary,
              ),
              child: actionIcon == null
                  ? Text(action, maxLines: 1, overflow: TextOverflow.ellipsis)
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(actionIcon, size: 18),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            action,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
}

/// Segmented section switcher pill: Store | Marketplace | Repair.
class SectionSwitcher extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int> onSelect;
  const SectionSwitcher({
    super.key,
    required this.activeIndex,
    required this.onSelect,
  });

  static const _tabs = [
    (
      label: 'Store',
      icon: Icons.storefront_outlined,
      activeIcon: Icons.storefront_rounded,
      flex: 9,
    ),
    (
      label: 'Marketplace',
      icon: Icons.shopping_bag_outlined,
      activeIcon: Icons.shopping_bag_rounded,
      flex: 12,
    ),
    (
      label: 'Repair',
      icon: Icons.build_outlined,
      activeIcon: Icons.build_rounded,
      flex: 9,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.colors.surfaceMuted,
        borderRadius: BorderRadius.circular(18),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          // The selection is one pill that slides between tabs rather than
          // three pills fading in and out: the eye follows the movement and
          // the switch reads as a single control.
          final totalFlex = _tabs
              .fold<int>(0, (sum, t) => sum + t.flex)
              .toDouble();
          final widths = [
            for (final t in _tabs) box.maxWidth * t.flex / totalFlex,
          ];
          var left = 0.0;
          for (var i = 0; i < activeIndex && i < widths.length; i++) {
            left += widths[i];
          }

          return SizedBox(
            height: 44,
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: motionOf(
                    context,
                    const Duration(milliseconds: 260),
                  ),
                  curve: Motion.move,
                  left: left,
                  top: 0,
                  bottom: 0,
                  width: widths[activeIndex.clamp(0, widths.length - 1)],
                  child: Container(
                    decoration: BoxDecoration(
                      color: context.colors.actionPrimary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < _tabs.length; i++)
                      Expanded(
                        flex: _tabs[i].flex,
                        child: _SectionSwitchTab(
                          label: _tabs[i].label,
                          icon: i == activeIndex
                              ? _tabs[i].activeIcon
                              : _tabs[i].icon,
                          selected: i == activeIndex,
                          onTap: () {
                            if (i != activeIndex) AppHaptics.tap();
                            onSelect(i);
                          },
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SectionSwitchTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _SectionSwitchTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppPalette.transparent,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          // The pill behind the row paints the selection; this stays clear.
          color: AppPalette.transparent,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.08 : 1.0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutBack,
                child: Icon(
                  icon,
                  size: 17,
                  color: selected
                      ? context.colors.markOn(context.colors.actionPrimary)
                      : context.colors.mainInk,
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedDefaultTextStyle(
                    duration: motionOf(context, Motion.micro),
                    curve: Motion.enter,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      letterSpacing: -0.2,
                      color: selected
                          ? context.colors.onActionPrimary
                          : context.colors.textPrimary,
                    ),
                    child: Text(label, maxLines: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
