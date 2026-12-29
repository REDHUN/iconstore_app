import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_buttons.dart';
import '../../../ui/components/even_lines.dart';

/// A sheet with nothing on it yet: a picture in a round light, what is missing,
/// and the button that helps. The empty cart, and the Seller hub of somebody who
/// is not logged in.
class LightEmpty extends StatelessWidget {
  final String picture;
  final double pictureHeight;
  final String title;
  final String line;
  final String action;
  final VoidCallback onAction;

  const LightEmpty({
    super.key,
    required this.picture,
    this.pictureHeight = AppCart.bagHeight,
    required this.title,
    required this.line,
    required this.action,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Align(
            alignment: AppCart.emptyAt,
            child: Padding(
              padding:
                  AppCart.emptyPad +
                  EdgeInsets.only(
                    left: inset.left,
                    right: inset.right,
                    bottom: inset.bottom,
                  ),
              child: LightEmptyBody(
                picture: picture,
                pictureHeight: pictureHeight,
                title: title,
                line: line,
                action: action,
                onAction: onAction,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What is on it, for a page that scrolls by itself.
class LightEmptyBody extends StatelessWidget {
  final String picture;
  final double pictureHeight;
  final String title;

  /// Nothing, where the title says it all.
  final String? line;

  /// The button is only there while [onAction] is.
  final String? action;
  final VoidCallback? onAction;

  const LightEmptyBody({
    super.key,
    required this.picture,
    this.pictureHeight = AppCart.bagHeight,
    required this.title,
    this.line,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Center(
        child: RoundLight(
          size: AppCart.light,
          child: Image.asset(
            picture,
            height: pictureHeight,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
      ),
      const SizedBox(height: AppCart.emptyTitleTop),
      LightWords(title: title, line: line, action: action, onAction: onAction),
    ],
  );
}

/// The round light behind a picture, with [child] in the middle of it.
class RoundLight extends StatelessWidget {
  final double size;
  final Widget? child;

  const RoundLight({super.key, required this.size, this.child});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      gradient: AppRepair.light(context.colors),
      shape: BoxShape.circle,
    ),
    child: child,
  );
}

/// The title, the sentence and the button under the picture.
class LightWords extends StatelessWidget {
  final String title;
  final String? line;
  final String? action;
  final VoidCallback? onAction;
  final double buttonTop;

  /// The button waits for an answer: it is there and cannot be pressed.
  final bool waiting;

  /// A screen reader reads the title and the sentence as one, and with [announce]
  /// does so by itself when they appear.
  final bool asOne;
  final bool announce;

  const LightWords({
    super.key,
    required this.title,
    this.line,
    this.action,
    this.onAction,
    this.buttonTop = AppCart.emptyButtonTop,
    this.waiting = false,
    this.asOne = false,
    this.announce = false,
  });

  @override
  Widget build(BuildContext context) {
    final words = _words(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (asOne)
          MergeSemantics(
            child: Semantics(
              liveRegion: announce,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: words,
              ),
            ),
          )
        else
          ...words,
        if (onAction != null) ...[
          SizedBox(height: buttonTop),
          PrimaryButton(
            label: action!,
            onPressed: waiting ? null : onAction,
            height: AppCart.emptyButton,
            radius: AppRepair.barButtonR,
            color: context.market.fill,
            restColor: AppRepair.rest(context.colors),
            restLabelColor: AppRepair.small(context.text).color,
          ),
        ],
      ],
    );
  }

  List<Widget> _words(BuildContext context) => [
    Semantics(
      header: true,
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: AppCart.emptyTitle(context.text),
      ),
    ),
    if (line case final line?) ...[
      const SizedBox(height: AppCart.emptyTextTop),
      EvenLines(line, style: AppCart.emptyText(context.text)),
    ],
  ];
}
