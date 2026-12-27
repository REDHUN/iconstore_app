import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/fit_labels.dart';
import '../../onboarding/widgets/onboarding_picture.dart';

/// The name of the page and its buttons.
class RepairTitle extends StatelessWidget {
  final VoidCallback onRepairs;

  /// Null where Account is in the bar at the bottom.
  final VoidCallback? onAccount;

  const RepairTitle({super.key, required this.onRepairs, this.onAccount});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppRepair.titleTop),
    child: Row(
      children: [
        Expanded(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppMasthead.maxTextScale,
            child: Builder(
              builder: (context) => Semantics(
                header: true,
                child: Text(
                  'Repair',
                  maxLines: 1,
                  style: AppRepair.title(context.text),
                ),
              ),
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(AppRepair.actionOut, 0),
          child: Row(
            children: [
              _action(context, AppGlyph.receipt, 'My repairs', onRepairs),
              if (onAccount case final open?)
                _action(context, AppGlyph.user, 'Account', open),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _action(
    BuildContext context,
    AppGlyph glyph,
    String name,
    VoidCallback onTap,
  ) => Tooltip(
    message: name,
    excludeFromSemantics: true,
    child: AppPressable(
      onTap: onTap,
      semanticLabel: name,
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: AppIcon(glyph, color: context.market.mark),
      ),
    ),
  );
}

/// "What needs fixing?", with the boy who does it standing behind the card under
/// it. The words keep their room and the boy gets smaller.
class RepairQuestion extends StatelessWidget {
  const RepairQuestion({super.key});

  static const _hint = 'Tap a service or pick a brand below.';

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scaler = MediaQuery.textScalerOf(context);
      final question = AppRepair.question(context.text);
      final size = question.fontSize!;
      final boy = AppRepair.boyScale(
        box.maxWidth,
        scaler.scale(size) / size,
        MediaQuery.sizeOf(context).width,
      );
      if (boy == 0) {
        return Padding(
          padding: const EdgeInsets.only(
            top: AppRepair.wordsTopAlone,
            bottom: AppRepair.wordsFootAlone,
          ),
          child: _words(context, question, box.maxWidth),
        );
      }
      final room =
          box.maxWidth -
          (AppRepair.rowWidth - AppRepair.boyFrom) * boy -
          (AppRepair.boyFrom - AppRepair.words);
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppRepair.rowHeight),
        child: Stack(
          alignment: Alignment.bottomLeft,
          children: [
            // Cut off where the card begins; he may reach into the margin.
            Positioned(
              right: 0,
              bottom: 0,
              width: AppRepair.rowWidth * boy,
              height: AppRepair.rowHeight * boy,
              child: ExcludeSemantics(
                child: ClipRect(
                  clipper: const _FootOnly(),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _at(
                        AppRepair.lightAt,
                        boy,
                        DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppRepair.light(context.colors),
                          ),
                        ),
                      ),
                      _at(
                        AppRepair.boyAt,
                        boy,
                        OnboardingPicture(
                          part: const WelcomePart(
                            AppRepair.boyPicture,
                            AppRepair.boyAt,
                          ),
                          width: AppRepair.boyAt.width * boy,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: AppRepair.wordsFoot),
              child: SizedBox(
                width: room,
                child: _words(context, question, AppRepair.words),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _at(Rect place, double scale, Widget child) => Positioned(
    left: place.left * scale,
    top: place.top * scale,
    width: place.width * scale,
    height: place.height * scale,
    child: child,
  );

  Widget _words(BuildContext context, TextStyle question, double width) {
    final hint = AppRepair.hint(context.text);
    final scaler = MediaQuery.textScalerOf(context);
    final room = scaler.scale(width).clamp(0.0, double.infinity);
    return LayoutBuilder(
      builder: (context, box) {
        final wide = room < box.maxWidth ? room : box.maxWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: wide,
              child: Semantics(
                header: true,
                child: Text('What needs fixing?', style: question),
              ),
            ),
            const SizedBox(height: AppRepair.hintTop),
            SizedBox(
              width: evenWidth(context, _hint, hint, width: wide),
              child: Text(_hint, style: hint),
            ),
          ],
        );
      },
    );
  }
}

/// Cuts at the foot and nowhere else.
class _FootOnly extends CustomClipper<Rect> {
  const _FootOnly();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-size.width, -size.height, size.width * 2, size.height);

  @override
  bool shouldReclip(_FootOnly old) => false;
}
