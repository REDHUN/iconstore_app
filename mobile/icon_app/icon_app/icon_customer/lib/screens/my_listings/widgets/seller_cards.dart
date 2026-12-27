import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_buttons.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_surface.dart';
import '../../../ui/components/drawing.dart';
import '../../../ui/components/fit_labels.dart';
import 'seller_top.dart' show chatsWords;

/// [words] on one line where they nearly fit on it, or else on two.
class _Line extends StatelessWidget {
  final String words;
  final TextStyle style;

  const _Line(this.words, this.style);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scaler = MediaQuery.textScalerOf(context);
      final wide = labelWidth(context, words, style, scaler);
      return Text(
        words,
        style: style,
        textScaler: wide * AppSeller.lineLeast > box.maxWidth
            ? scaler
            : fitLabels(
                context,
                labels: [words],
                style: style,
                room: box.maxWidth,
              ),
      );
    },
  );
}

/// "What are you selling?": the way to a new ad.
class SellPhoneCard extends StatelessWidget {
  final VoidCallback onStart;

  const SellPhoneCard({super.key, required this.onStart});

  static const _title = 'What are you selling?';
  static const _model = 'Your phone model, e.g. iPhone 13';

  void _start() {
    AppHaptics.tap();
    onStart();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final scaler = MediaQuery.textScalerOf(context);
    final mark = AppSeller.mark(context.colors);

    return Container(
      decoration: softCard(context, AppSeller.sellR),
      padding: const EdgeInsets.all(AppSeller.sellPad),
      child: LayoutBuilder(
        builder: (context, box) {
          // The tag is a decoration: it makes room for large words.
          final beside =
              box.maxWidth - AppSeller.tagRoom >=
              labelWidth(context, _title, AppSeller.sellTitle(text), scaler);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              if (beside)
                Positioned(
                  top: AppSeller.tagTop,
                  right: AppSeller.tagRight,
                  width: AppSeller.tagWidth,
                  height: AppSeller.tagHeight,
                  child: const Drawing(
                    AppSeller.tag,
                    height: AppSeller.tagHeight,
                  ),
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.only(
                      right: beside ? AppSeller.tagRoom : 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(_title, style: AppSeller.sellTitle(text)),
                        ),
                        const SizedBox(height: AppSeller.sellTextTop),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: scaler.scale(AppSeller.sellWords),
                          ),
                          child: Text(
                            'Free to post. Buyers near you can chat with you.',
                            style: AppSeller.sellText(text),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSeller.fieldTop),
                  AppPressableCard(
                    onTap: _start,
                    semanticLabel: _model,
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: AppSeller.field,
                      ),
                      padding: AppSeller.fieldPad,
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: AppSeller.fieldR,
                        border: Border.all(
                          color: context.market.fieldEdge,
                          width: AppSeller.fieldLine,
                        ),
                      ),
                      child: Row(
                        children: [
                          AppIcon(
                            AppGlyph.phone,
                            size: AppSeller.fieldIcon,
                            color: mark,
                          ),
                          const SizedBox(width: AppSeller.fieldGap),
                          Expanded(
                            child: _Line(_model, AppSeller.fieldWords(text)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSeller.photosTop),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSeller.photosSide,
                    ),
                    child: Row(
                      children: [
                        AppIcon(
                          AppGlyph.camera,
                          size: AppSeller.photosIcon,
                          color: mark,
                        ),
                        const SizedBox(width: AppSeller.photosGap),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: 'Photos:',
                                  style: AppSeller.photosLead(text),
                                ),
                                const TextSpan(text: ' Front, Back, Bill'),
                              ],
                            ),
                            style: AppSeller.photos(text),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSeller.continueTop),
                  PrimaryButton(
                    label: 'Continue',
                    onPressed: _start,
                    glyph: AppGlyph.arrowRight,
                    iconTrailing: true,
                    height: AppSeller.button,
                    radius: AppSeller.buttonR,
                    color: context.market.fill,
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The other way to sell: straight to the shop.
class SellToIconCard extends StatelessWidget {
  final VoidCallback onTap;

  const SellToIconCard({super.key, required this.onTap});

  static const _title = 'Want cash today instead?';
  static const _line = 'Sell to iCON with free pickup';

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final line = AppSeller.cashLine(context.colors);
    return AppPressableCard(
      onTap: () {
        AppHaptics.tap();
        onTap();
      },
      semanticLabel: '$_title $_line',
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSeller.cash),
        padding: AppSeller.cashPad,
        decoration: BoxDecoration(
          gradient: AppSeller.cashGround(context.colors),
          borderRadius: AppSeller.cardR,
        ),
        child: Row(
          children: [
            const Drawing(AppSeller.coin, height: AppSeller.coinSize),
            const SizedBox(width: AppSeller.cashGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Line(_title, AppSeller.cashTitle(text)),
                  const SizedBox(height: AppSeller.cashLineTop),
                  _Line(_line, AppSeller.cashWords(text, line)),
                ],
              ),
            ),
            const SizedBox(width: AppSeller.cashArrowGap),
            AppIcon(AppGlyph.chevronRight, size: AppSeller.arrow, color: line),
          ],
        ),
      ),
    );
  }
}

/// Chats and Saved ads side by side, or under each other where the words need
/// it.
class SellerShortcuts extends StatelessWidget {
  final int waiting;
  final VoidCallback onChats;
  final VoidCallback onSaved;

  const SellerShortcuts({
    super.key,
    required this.waiting,
    required this.onChats,
    required this.onSaved,
  });

  static const _chats = 'Chats';
  static const _saved = 'Saved ads';

  @override
  Widget build(BuildContext context) {
    final style = AppSeller.shortcutWords(context.text);
    final scaler = MediaQuery.textScalerOf(context);
    double words(String label) => labelWidth(context, label, style, scaler);

    // How wide the wider one of the two is.
    double needs({required bool tight}) {
      final gap = tight ? AppSeller.shortcutTightGap : AppSeller.shortcutEndGap;
      final number = waiting > 0
          ? gap +
                math.max(
                  AppSeller.pill,
                  AppSeller.pillPad.horizontal + words('$waiting'),
                )
          : 0.0;
      return (tight ? AppSeller.shortcutTight : AppSeller.shortcutPad)
              .horizontal +
          AppSeller.shortcutIcon +
          AppSeller.shortcutIconGap +
          math.max(words(_chats) + number, words(_saved)) +
          gap +
          AppSeller.arrow +
          1;
    }

    return LayoutBuilder(
      builder: (context, box) {
        final half = (box.maxWidth - AppSeller.shortcutGap) / 2;
        final beside = needs(tight: true) <= half;
        final tight = beside && needs(tight: false) > half;

        final chats = _Shortcut(
          glyph: AppGlyph.message,
          label: _chats,
          number: waiting,
          semanticLabel: chatsWords(waiting),
          tight: tight,
          onTap: onChats,
        );
        // Without a number: what a customer has saved is not a task.
        final saved = _Shortcut(
          glyph: AppGlyph.heart,
          label: _saved,
          semanticLabel: _saved,
          tight: tight,
          onTap: onSaved,
        );
        return beside
            ? Row(
                children: [
                  Expanded(child: chats),
                  const SizedBox(width: AppSeller.shortcutGap),
                  Expanded(child: saved),
                ],
              )
            : Column(
                children: [
                  chats,
                  const SizedBox(height: AppSeller.shortcutGap),
                  saved,
                ],
              );
      },
    );
  }
}

class _Shortcut extends StatelessWidget {
  final AppGlyph glyph;
  final String label;
  final int number;
  final String semanticLabel;
  final bool tight;
  final VoidCallback onTap;

  const _Shortcut({
    required this.glyph,
    required this.label,
    this.number = 0,
    required this.semanticLabel,
    required this.tight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final gap = tight ? AppSeller.shortcutTightGap : AppSeller.shortcutEndGap;
    return AppPressableCard(
      onTap: () {
        AppHaptics.tap();
        onTap();
      },
      semanticLabel: semanticLabel,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSeller.shortcut),
        padding: tight ? AppSeller.shortcutTight : AppSeller.shortcutPad,
        decoration: softCard(context, AppSeller.shortcutR),
        child: Row(
          children: [
            AppIcon(
              glyph,
              size: AppSeller.shortcutIcon,
              color: AppSeller.mark(colors),
            ),
            const SizedBox(width: AppSeller.shortcutIconGap),
            Expanded(child: Text(label, style: AppSeller.shortcutWords(text))),
            if (number > 0) ...[
              SizedBox(width: gap),
              Container(
                constraints: const BoxConstraints(
                  minWidth: AppSeller.pill,
                  minHeight: AppSeller.pill,
                ),
                padding: AppSeller.pillPad,
                decoration: BoxDecoration(
                  color: AppSeller.count(colors),
                  borderRadius: AppRadius.chipR,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    '$number',
                    style: AppSeller.pillWords(
                      text,
                      AppSeller.renewWords(colors),
                    ),
                  ),
                ),
              ),
            ],
            SizedBox(width: gap),
            AppIcon(
              AppGlyph.chevronRight,
              size: AppSeller.arrow,
              color: AppSeller.fieldWords(text).color,
            ),
          ],
        ),
      ),
    );
  }
}

/// How all ads of the seller are doing.
class SellerStats extends StatelessWidget {
  final int views;
  final int leads;
  final int saved;

  const SellerStats({
    super.key,
    required this.views,
    required this.leads,
    required this.saved,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final cells = [(views, 'Views'), (leads, 'Leads'), (saved, 'Saved')];
    return Container(
      decoration: softCard(context, AppSeller.cardR),
      padding: AppSeller.statsPad,
      child: Row(
        children: [
          for (final (number, words) in cells) ...[
            if (words != cells.first.$2)
              Container(
                width: AppSize.hairline,
                height: AppSeller.statRule,
                color: context.market.fieldRule,
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSeller.statSide,
                ),
                child: MergeSemantics(
                  child: Column(
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('$number', style: AppSeller.stat(text)),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(words, style: AppSeller.statWords(text)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Where the ads will be, for somebody who has none.
class SellerNoAds extends StatelessWidget {
  const SellerNoAds({super.key});

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your ads will live here', style: AppSeller.emptyTitle(text)),
        const SizedBox(height: AppSeller.emptyLineTop),
        Text(
          'Post your first phone above. Views and chats show up on each ad.',
          style: AppSeller.emptyText(text),
        ),
      ],
    );
    return Container(
      decoration: softCard(context, AppSeller.cardR),
      padding: AppSeller.emptyPad,
      child: Row(
        children: [
          Container(
            width: AppSeller.emptyTile.width,
            height: AppSeller.emptyTile.height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppRepair.tile(context.colors),
              borderRadius: AppSeller.emptyTileR,
            ),
            child: const Drawing(
              AppSeller.phone,
              height: AppSeller.phoneHeight,
            ),
          ),
          const SizedBox(width: AppSeller.emptyGap),
          Expanded(child: words),
        ],
      ),
    );
  }
}

/// One sentence in a card: there is no ad behind the chosen filter.
class SellerNote extends StatelessWidget {
  final String words;

  const SellerNote(this.words, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    decoration: softCard(context, AppSeller.cardR),
    padding: AppSeller.notePad,
    child: Text(
      words,
      textAlign: TextAlign.center,
      style: AppSeller.note(context.text),
    ),
  );
}
