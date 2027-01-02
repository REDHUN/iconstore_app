import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../common/widgets/common.dart' show AppHaptics;
import '../../../state/market_state.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../post_listing_view_model.dart';
import 'ad_parts.dart';

/// What the seller writes about the phone. It grows with the words, and scrolls
/// when there are more of them.
class AdDescription extends StatefulWidget {
  final TextEditingController controller;

  const AdDescription({super.key, required this.controller});

  @override
  State<AdDescription> createState() => _AdDescriptionState();
}

class _AdDescriptionState extends State<AdDescription> {
  late final _focus = FocusNode()..addListener(() => setState(() {}));

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: _focus.requestFocus,
    excludeFromSemantics: true,
    child: AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.press),
      constraints: const BoxConstraints(minHeight: AppNewAd.description),
      decoration: AppLogin.box(
        context.colors,
        open: _focus.hasFocus,
        radius: AppNewAd.descriptionR,
      ),
      child: Semantics(
        label: 'Description',
        child: TextField(
          controller: widget.controller,
          focusNode: _focus,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          minLines: AppNewAd.descriptionLeast,
          maxLines: AppNewAd.descriptionLines,
          inputFormatters: [
            LengthLimitingTextInputFormatter(
              PostListingViewModel.descriptionLength,
            ),
          ],
          style: AppSell.fieldTyped(context.text),
          cursorColor: context.market.mark,
          decoration: InputDecoration(
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            isDense: true,
            contentPadding: AppNewAd.descriptionPad,
            hintText: 'Describe your phone honestly',
            hintMaxLines: AppNewAd.descriptionLeast,
            hintStyle: AppSell.fieldHint(context.text),
          ),
        ),
      ),
    ),
  );
}

/// Where the phone is. A tap opens the map.
class AdPlace extends StatelessWidget {
  final MarketPlace? place;
  final VoidCallback onTap;

  const AdPlace({super.key, required this.place, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (name, area) = _words(place);
    return AdCard(
      tile: AdTile(
        size: AppNewAd.placeTile,
        radius: AppNewAd.placeTileR,
        glyph: AppGlyph.pin,
        icon: AppNewAd.placeIcon,
        ground: AppNewAd.placeGround(context.colors),
        mark: AppNewAd.placeMark(context.colors),
      ),
      name: name,
      line: area,
      onTap: () {
        AppHaptics.tap();
        onTap();
      },
      height: AppNewAd.place,
      padding: AppNewAd.placePad,
    );
  }

  /// "Alappuzha", and "Kerala, India" of "Alappuzha, Kerala, India".
  static (String, String?) _words(MarketPlace? place) {
    if (place == null) return ('Pick where the phone is', null);
    final name = place.name.trim();
    final label = place.label.trim();
    if (name.isEmpty) return (label, null);
    final area = label.startsWith('$name, ')
        ? label.substring(name.length + 2)
        : label;
    return (name, area.isEmpty || area == name ? null : area);
  }
}

/// A question of yes or no, with a switch at the end of its row.
class AdSwitch extends StatelessWidget {
  final String label;
  final bool on;
  final ValueChanged<bool> onChanged;

  const AdSwitch({
    super.key,
    required this.label,
    required this.on,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    void tap() {
      AppHaptics.tap();
      onChanged(!on);
    }

    return Semantics(
      toggled: on,
      label: label,
      onTap: tap,
      excludeSemantics: true,
      child: AppPressable(
        onTap: tap,
        child: Padding(
          padding: AppNewAd.chatPad,
          child: Row(
            children: [
              Expanded(
                child: Text(label, style: AppNewAd.chatWords(context.text)),
              ),
              const SizedBox(width: AppNewAd.rowGap),
              AnimatedContainer(
                duration: AppMotion.of(context, AppMotion.press),
                width: AppNewAd.toggle.width,
                height: AppNewAd.toggle.height,
                padding: AppNewAd.togglePad,
                alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: on
                      ? context.market.fill
                      : AppNewAd.toggleRest(context.colors),
                  borderRadius: AppNewAd.toggleR,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppNewAd.toggleDotColor,
                    shape: BoxShape.circle,
                    boxShadow: context.market.chipShadow,
                  ),
                  child: const SizedBox.square(dimension: AppNewAd.toggleDot),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What happens with the ad and with the number.
class AdNote extends StatelessWidget {
  const AdNote({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: AppNewAd.notePad,
    decoration: BoxDecoration(
      color: AppSell.pale(context.colors),
      borderRadius: AppNewAd.noteR,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(
          AppGlyph.shield,
          size: AppNewAd.noteIcon,
          color: AppNewAd.tileMark(context.colors),
        ),
        const SizedBox(width: AppNewAd.noteGap),
        Expanded(
          child: Text(
            'Your ad goes live right away. Your number is shown only to '
            'logged-in iCON users.',
            style: AppNewAd.note(context.text),
          ),
        ),
      ],
    ),
  );
}
