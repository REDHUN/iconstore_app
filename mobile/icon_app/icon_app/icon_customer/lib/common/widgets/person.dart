import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import '../../ui/components/app_glyph.dart';
import '../../ui/components/fit_labels.dart';

/// The first letter of somebody's name on a round ground, or a person while
/// there is no name. A screen reader hears the name that stands beside it.
class InitialDisc extends StatelessWidget {
  final String name;
  final double size;
  final double icon;
  final TextStyle Function(AppTextStyles text, Color on) letter;

  /// It stands on a dark ground, where the main colour could not be seen.
  final bool onDark;

  const InitialDisc({
    super.key,
    required this.name,
    required this.size,
    required this.icon,
    required this.letter,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final on = onDark ? AppMarket.ink(text) : context.market.onFill;
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor: onDark ? context.colors.surface : context.market.fill,
        child: name.isEmpty
            ? AppIcon(AppGlyph.user, size: icon, color: on)
            : MediaQuery.withNoTextScaling(
                child: Text(
                  name.characters.first.toUpperCase(),
                  style: letter(text, on),
                ),
              ),
      ),
    );
  }
}

/// A name of whatever length: on more lines when it is long, and a little
/// smaller rather than broken inside a word.
class PersonName extends StatelessWidget {
  final String name;
  final TextStyle style;

  const PersonName(this.name, {super.key, required this.style});

  static const _lines = 3;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Text(
      name,
      maxLines: _lines,
      overflow: TextOverflow.ellipsis,
      style: style,
      textScaler: fitWords(
        context,
        labels: [name],
        style: style,
        room: box.maxWidth,
      ),
    ),
  );
}
