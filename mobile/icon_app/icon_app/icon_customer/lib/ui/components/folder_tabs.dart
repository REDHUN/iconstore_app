import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_glyph.dart';
import 'fit_labels.dart';

/// One tab of a [FolderTabs].
class FolderTab {
  final String label;
  final AppGlyph glyph;

  const FolderTab({required this.label, required this.glyph});
}

/// ─────────────────────────────────────────────────────────────────────────────
/// Store, Marketplace, Repair: three folder tabs on one panel.
///
/// The open tab and the panel under it are a single outline, so what is in
/// [child] reads as belonging to the tab that is open. When another is chosen
/// the tab slides across and the panel stays where it is.
///
/// Every measurement comes from the width it is given ([AppMasthead.folder]);
/// nothing assumes a 412 phone.
///
/// Draw it inside [InverseColors] or [HeaderColors].
/// ─────────────────────────────────────────────────────────────────────────────
class FolderTabs extends StatelessWidget {
  final List<FolderTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// What is on the panel: the logo row, the condition tabs, the search field.
  final Widget child;

  /// The page the tabs stand on, when there is no panel between the two. The
  /// open tab is then a piece of that page rather than a pane of glass.
  final Color? page;

  /// What the open tab and its panel are made of. Null is what the masthead's
  /// colours say, which on their own are glass: a pale pane that takes the
  /// colour of whatever is behind it.
  final Gradient? panel;

  /// Leaves out the outline, for a page that draws a [FolderShape] of its own
  /// behind these. Marketplace does: its white runs on under the whole list.
  final bool bare;

  /// Drawn over the panel and under everything on it: the shop's animation. It
  /// is given the size of the tabs and the panel together, and may reach above
  /// them.
  final Widget? between;

  const FolderTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    required this.child,
    this.page,
    this.panel,
    this.bare = false,
    this.between,
  });

  /// The height of the tabs alone, at the text size in [context].
  static double tabHeightOf(BuildContext context) =>
      AppMasthead.tabHeight * AppMasthead.scaleOf(context);

  @override
  Widget build(BuildContext context) {
    final tabHeight = tabHeightOf(context);
    final selected = selectedIndex.clamp(0, tabs.length - 1);

    return Stack(
      children: [
        if (!bare)
          Positioned.fill(
            child: FolderShape(
              selectedIndex: selected,
              count: tabs.length,
              page: page,
              panel: panel,
            ),
          ),
        if (between != null) Positioned.fill(child: between!),
        // Full width whatever is on the panel: it is this that sizes the Stack,
        // and tabs hanging outside it would be drawn but not tappable.
        Container(
          width: double.infinity,
          padding: EdgeInsets.only(top: tabHeight),
          child: child,
        ),
        Positioned(
          top: 0,
          left: AppSpacing.page,
          right: AppSpacing.page,
          // The tab is drawn 46 high. What takes the tap reaches a little way
          // into the empty top of the panel to make a full 48.
          height: tabHeight < AppSize.minTap ? AppSize.minTap : tabHeight,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppMasthead.maxTextScale,
            child: LayoutBuilder(
              builder: (context, box) {
                // "Marketplace" is the longest word here and it is a name: on a
                // narrow phone at a large text size all three get smaller,
                // rather than one of them ending in dots.
                final scaler = fitLabels(
                  context,
                  labels: [for (final tab in tabs) tab.label],
                  style: context.text.label,
                  room:
                      box.maxWidth / tabs.length -
                      AppSpacing.s4 * 2 -
                      AppSize.iconTab -
                      AppSpacing.s8,
                );
                return Row(
                  children: [
                    for (var i = 0; i < tabs.length; i++)
                      Expanded(
                        child: _tab(
                          context,
                          i,
                          i == selected,
                          tabHeight,
                          scaler,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _tab(
    BuildContext context,
    int index,
    bool open,
    double height,
    TextScaler scaler,
  ) {
    final masthead = context.masthead;
    final tab = tabs[index];
    // On a tab cut from the page the ink is the page's own.
    final onPage = open && page != null;
    final ink = !open
        ? masthead.tabRest
        : onPage
        ? masthead.pageTab
        : masthead.tab;

    return Semantics(
      button: true,
      selected: open,
      label: tab.label,
      onTap: () => onChanged(index),
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(index),
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppIcon(
                      tab.glyph,
                      size: AppSize.iconTab,
                      color: !open
                          ? masthead.tabIconRest
                          : onPage
                          ? masthead.pageTabIcon
                          : masthead.tabIcon,
                      tint: AppMasthead.iconTint,
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Text(
                      tab.label,
                      maxLines: 1,
                      textScaler: scaler,
                      style: context.text.label.copyWith(color: ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The outline of [FolderTabs] by itself: the open tab and the panel under it,
/// as large as the box it is given.
class FolderShape extends StatelessWidget {
  final int selectedIndex;
  final int count;

  /// See [FolderTabs.page] and [FolderTabs.panel].
  final Color? page;
  final Gradient? panel;

  const FolderShape({
    super.key,
    required this.selectedIndex,
    required this.count,
    this.page,
    this.panel,
  });

  @override
  Widget build(BuildContext context) {
    final masthead = context.masthead;
    final tabHeight = FolderTabs.tabHeightOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: selectedIndex.toDouble()),
      duration: AppMotion.of(context, AppMotion.standard),
      curve: AppMotion.curve,
      builder: (context, index, _) => CustomPaint(
        painter: _FolderPainter(
          index: index,
          count: count,
          tabHeight: tabHeight,
          page: page,
          panel: panel ?? masthead.panel,
          edge: masthead.panelEdge,
        ),
      ),
    );
  }
}

class _FolderPainter extends CustomPainter {
  final double index;
  final int count;
  final double tabHeight;
  final Color? page;
  final Gradient panel;
  final Gradient edge;

  const _FolderPainter({
    required this.index,
    required this.count,
    required this.tabHeight,
    required this.page,
    required this.panel,
    required this.edge,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final page = this.page;
    final path = AppMasthead.folder(
      // The page has no bottom corners to round here; they are below the edge.
      page == null ? size : size + const Offset(0, AppMasthead.sheetRadius),
      index: index,
      count: count,
      gutter: AppSpacing.page,
      tabHeight: tabHeight,
    );
    final box = Offset.zero & size;
    if (page != null) {
      canvas
        ..save()
        ..clipRect(box)
        ..drawPath(path, Paint()..color = page)
        ..restore();
      return;
    }
    canvas
      ..drawPath(path, Paint()..shader = panel.createShader(box))
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppSize.hairline
          ..shader = edge.createShader(box),
      );
  }

  @override
  bool shouldRepaint(_FolderPainter old) =>
      old.index != index ||
      old.count != count ||
      old.tabHeight != tabHeight ||
      old.edge != edge ||
      old.page != page ||
      old.panel != panel;
}
