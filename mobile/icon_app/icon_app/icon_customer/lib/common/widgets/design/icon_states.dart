import 'package:flutter/material.dart';

import '../../../core/api.dart';
import '../../../core/design.dart';
import '../../../theme/theme.dart';
import '../animations/animated_empty_state.dart';
import '../../widgets/shimmer.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Loading, empty and error states.
///
/// Three rules, applied everywhere:
///   * a screen that is *filling* shows a skeleton in the shape of its content,
///     never a spinner in the middle of a blank page;
///   * a screen that is *empty* says why and offers one way forward;
///   * a screen that *failed* distinguishes "you are offline" from "we broke",
///     because the user can only act on the first.
/// ─────────────────────────────────────────────────────────────────────────────

/// The shapes a skeleton can take, so a caller asks for "a product grid" and
/// not for a stack of grey rectangles.
enum IconSkeleton {
  /// Two-column cards: the store home, a category listing, search results.
  productGrid,

  /// A horizontal rail of product cards.
  productRail,

  /// The store home, whole: banner, trust strip, categories, grid.
  storeHome,

  /// Marketplace listing cards.
  marketGrid,

  /// A brand or category picker.
  brandGrid,

  /// A product detail page.
  detail,

  /// A list of rows.
  list,
}

/// A skeleton in the shape of the content that is coming.
class IconSkeletonLoader extends StatelessWidget {
  final IconSkeleton shape;

  const IconSkeletonLoader(this.shape, {super.key});

  @override
  Widget build(BuildContext context) => switch (shape) {
    IconSkeleton.productGrid => const ShimmerProductGrid(),
    IconSkeleton.productRail => const ShimmerProductGrid(count: 2),
    IconSkeleton.storeHome => const ShimmerShopHome(),
    IconSkeleton.marketGrid => const ShimmerMarketGrid(),
    IconSkeleton.brandGrid => const ShimmerBrandGrid(),
    IconSkeleton.detail => const ShimmerDetail(),
    IconSkeleton.list => const ShimmerList(),
  };
}

/// An empty state: illustration, heading, explanation, one action.
///
/// A thin alias over [AnimatedEmptyState] so the design system has one name
/// for the thing; the illustration and motion live there.
class IconEmptyState extends StatelessWidget {
  final EmptyStateKind kind;
  final String? title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  const IconEmptyState({
    super.key,
    required this.kind,
    this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) => AnimatedEmptyState(
    kind: kind,
    title: title,
    message: message,
    actionLabel: actionLabel,
    onAction: onAction,
    compact: compact,
  );
}

/// An error state that tells the two failures apart.
///
/// An [ApiException] with the `network` code means the phone could not reach
/// us, which the user can fix; anything else is ours, which they can only
/// retry. Showing the same screen for both is what makes an app feel like it
/// is blaming the user for its own outage.
class IconErrorState extends StatelessWidget {
  final Object? error;
  final VoidCallback? onRetry;
  final bool compact;

  const IconErrorState({
    super.key,
    this.error,
    this.onRetry,
    this.compact = false,
  });

  /// Whether [error] is a connectivity failure rather than a server failure.
  static bool isOffline(Object? error) =>
      error is ApiException && (error.code == 'network' || error.status == 0);

  @override
  Widget build(BuildContext context) {
    final offline = isOffline(error);
    return AnimatedEmptyState(
      kind: offline ? EmptyStateKind.noInternet : EmptyStateKind.serverError,
      // The server's own words when it bothered to send any; our copy when the
      // failure was the transport, where the exception text is not news.
      message: offline || error == null ? null : '$error',
      onAction: onRetry,
      compact: compact,
    );
  }
}

/// A quiet inline notice, for a failure that should not take over the screen —
/// one section of a page that could not load while the rest did.
class IconInlineError extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const IconInlineError({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    return Container(
      margin: IconSpace.screenH,
      padding: const EdgeInsets.all(IconSpace.md),
      decoration: BoxDecoration(
        color: context.colors.dangerWash,
        borderRadius: BorderRadius.circular(IconRadius.md),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: d.error),
          const SizedBox(width: IconSpace.sm),
          Expanded(
            child: Text(
              message,
              style: context.iconType.caption.copyWith(
                color: context.colors.danger,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: context.colors.danger,
                // Was 32 high, under the 48dp floor this design system
                // declares for itself -- and this is the only way out of a
                // section that failed to load.
                minimumSize: const Size(0, IconSize.minTap),
                padding: const EdgeInsets.symmetric(horizontal: IconSpace.sm),
              ),
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }
}
