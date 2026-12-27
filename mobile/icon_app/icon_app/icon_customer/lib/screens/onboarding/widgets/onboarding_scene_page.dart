import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../theme/theme.dart';
import 'onboarding_layout.dart';
import 'onboarding_picture.dart';
import 'onboarding_scenes.dart';

/// The pictures and the words of one welcome page.
///
/// It stays where it is while the pager slides: what moves are its parts, each
/// by as much as the page is [away] from the open one. They follow the finger
/// for that reason, and stopping halfway and going back is the same way back.
class OnboardingScenePage extends StatelessWidget {
  final int index;
  final OnboardingLayout layout;

  /// 0 for the open page, 1 for the next one, -1 for the one before.
  final ValueGetter<double> away;
  final Listenable pager;

  /// Whether this page may float: it is the open one, and somebody is looking.
  final bool playing;

  const OnboardingScenePage({
    super.key,
    required this.index,
    required this.layout,
    required this.away,
    required this.pager,
    required this.playing,
  });

  @override
  Widget build(BuildContext context) {
    final scene = onboardingScenes[index];
    final at = layout.at;
    final still = AppMotion.reduced(context);

    Widget moving(
      Widget child, {
      required double Function(double away) strength,
      required Offset Function(double away) move,
      double scale = 1,
    }) => AnimatedBuilder(
      animation: pager,
      builder: (_, child) {
        // With reduced motion a page is there or it is not.
        final far = still ? away().roundToDouble() : away();
        return Opacity(
          opacity: strength(far),
          child: Transform.translate(offset: move(far) * scale, child: child),
        );
      },
      child: child,
    );

    Widget picture(int i, WelcomePart part) {
      final place = at.place(part.place);
      Widget child = OnboardingPicture(part: part, width: place.width);
      if (part.float case final time? when !still) {
        child = OnboardingFloat(
          time: time,
          from: AppWelcome.floatFrom[i % AppWelcome.floatFrom.length],
          reach: AppWelcome.floatReach * at.scale,
          playing: playing,
          child: child,
        );
      }
      return Positioned.fromRect(
        rect: place,
        child: moving(
          child,
          strength: part.person
              ? AppWelcome.personStrength
              : AppWelcome.itemStrength,
          move: part.person ? AppWelcome.personMove : AppWelcome.itemMove,
          scale: at.scale,
        ),
      );
    }

    Widget words = SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: layout.scrolls ? AppWelcome.moreFade : 0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              scene.heading,
              style: layout.heading,
              textScaler: layout.headingScaler,
            ),
          ),
          const SizedBox(height: AppWelcome.headingGap),
          SizedBox(
            width: layout.bodyWidths[index],
            child: Text(scene.body, style: layout.body),
          ),
        ],
      ),
    );
    if (layout.scrolls) {
      words = ShaderMask(
        shaderCallback: AppWelcome.more,
        blendMode: BlendMode.dstIn,
        child: words,
      );
    }
    words = moving(
      words,
      strength: AppWelcome.wordsStrength,
      move: AppWelcome.wordsMove,
    );

    return AnimatedBuilder(
      animation: pager,
      builder: (_, child) => ExcludeSemantics(
        excluding: away().round() != 0,
        // Back to where it was before the pager moved it.
        child: Transform.translate(
          offset: Offset(-away() * MediaQuery.sizeOf(context).width, 0),
          child: child,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Semantics(
              image: true,
              label: scene.description,
              sortKey: const OrdinalSortKey(0),
              child: ClipRect(
                clipper: _Stage(at.stage),
                child: Stack(
                  children: [
                    for (final (i, part) in scene.parts.indexed)
                      picture(i, part),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fromRect(
            rect: at.words,
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              sortKey: const OrdinalSortKey(1),
              child: at.sideways
                  ? Align(alignment: Alignment.centerLeft, child: words)
                  : words,
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps the pictures out of the panel while they come and go.
class _Stage extends CustomClipper<Rect> {
  final Rect stage;
  const _Stage(this.stage);

  @override
  Rect getClip(Size size) => stage;

  @override
  bool shouldReclip(_Stage old) => old.stage != stage;
}
