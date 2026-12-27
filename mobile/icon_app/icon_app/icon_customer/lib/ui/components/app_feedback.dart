import 'package:flutter/material.dart';

import '../../theme/theme.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The black toast: "Saved to Wishlist · View".
///
/// One function rather than a widget, because a toast has no place in a tree —
/// it is a thing that happens. It goes through [ScaffoldMessenger], so it
/// survives a route change and stacks properly with anything else that speaks.
///
/// Keep the words to one line. A toast that wraps is a message that should have
/// been a sheet.
/// ─────────────────────────────────────────────────────────────────────────────
void showAppToast(
  BuildContext context,
  String message, {

  /// A trailing action — "View", "Undo". Nothing irreversible belongs here:
  /// a toast is gone in four seconds and an action nobody saw is an action
  /// nobody took.
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = AppMotion.toast,
}) {
  final colors = context.colors;
  final messenger = ScaffoldMessenger.of(context);

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.text.bodySmall.copyWith(color: colors.textOnInverse),
        ),
        backgroundColor: colors.surfaceInverse,
        duration: duration,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonR),
        margin: const EdgeInsets.all(AppSpacing.s16),
        action: actionLabel == null
            ? null
            : SnackBarAction(
                label: actionLabel,
                textColor: colors.accentSoft,
                onPressed: onAction ?? () {},
              ),
      ),
    );
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A bottom sheet, over a scrim, rounded at the top.
///
/// Every sheet in the app comes through here so they all slide at the same
/// speed and sit on the same scrim — the filter sheet, the Renewed explainer,
/// the sort options. It is capped at 90% of the screen and scrolls inside that,
/// because a sheet that fills the screen is a page and should have been pushed
/// as one.
/// ─────────────────────────────────────────────────────────────────────────────
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,

  /// Lets the sheet be dragged to full height, for a filter sheet with many
  /// groups in it.
  bool expand = false,

  /// False for a sheet that must be answered rather than dismissed.
  bool dismissible = true,

  /// For a sheet over a page whose own panel is rounder.
  BorderRadius radius = AppRadius.sheetR,

  /// In place of the ordinary grip, for the look of another part of the app.
  Widget? handle,
}) {
  final colors = context.colors;

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    isDismissible: dismissible,
    enableDrag: dismissible,
    backgroundColor: colors.surface,
    barrierColor: colors.scrim,
    elevation: 0,
    useSafeArea: true,
    // [_SheetFrame] draws the handle; the theme's would be a second one.
    showDragHandle: false,
    shape: RoundedRectangleBorder(borderRadius: radius),
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * (expand ? 0.92 : 0.9),
    ),
    builder: (context) => _SheetFrame(
      handle: handle,
      child: Builder(builder: builder),
    ),
  );
}

/// The handle and the padding every sheet shares, so no sheet has to remember
/// to leave room for the keyboard or the home indicator.
class _SheetFrame extends StatelessWidget {
  final Widget child;
  final Widget? handle;
  const _SheetFrame({required this.child, this.handle});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          handle ??
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                child: Container(
                  height: 4,
                  width: 36,
                  decoration: BoxDecoration(
                    color: colors.borderStrong,
                    borderRadius: AppRadius.chipR,
                  ),
                ),
              ),
          Flexible(child: child),
        ],
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A sheet's own header: a title, an optional count of what is active, and a
/// "Clear all".
/// ─────────────────────────────────────────────────────────────────────────────
class SheetHeader extends StatelessWidget {
  final String title;

  /// "3 active", shown beside the title when anything is on.
  final int activeCount;

  final VoidCallback? onClearAll;

  const SheetHeader({
    super.key,
    required this.title,
    this.activeCount = 0,
    this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.s12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: context.text.titleSmall),
            ),
          ),
          if (activeCount > 0) ...[
            Text(
              '$activeCount active',
              style: context.text.caption.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(width: AppSpacing.s12),
          ],
          if (onClearAll != null && activeCount > 0)
            TextButton(
              onPressed: onClearAll,
              child: Text(
                'Clear all',
                style: context.text.buttonSmall.copyWith(
                  color: colors.textPrimary,
                  decoration: TextDecoration.underline,
                  decorationColor: colors.textPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
