import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';

/// Says that iCON staff have seen the phone, what they wrote and when.
class ListingInspectedBanner extends StatelessWidget {
  final Map<String, dynamic> listing;

  const ListingInspectedBanner({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final note = listing['inspection_note'] as String?;
    final on = listing['inspected_on'] as String?;
    return Container(
      padding: AppListing.notePad,
      decoration: BoxDecoration(
        color: AppListing.tile(context.colors),
        borderRadius: AppListing.tileR,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(
            AppGlyph.shield,
            size: AppListing.noteIcon,
            color: AppListing.mark(context.colors),
          ),
          const SizedBox(width: AppListing.noteIconGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('iCON inspected', style: AppListing.noteTitle(text)),
                const SizedBox(height: AppListing.noteTextTop),
                Text(
                  note?.isNotEmpty == true
                      ? note!
                      : 'A member of iCON staff has seen this phone and confirmed it matches the ad.',
                  style: AppListing.noteText(text),
                ),
                if (on != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppListing.noteDateTop),
                    child: Text(
                      'Checked on ${niceDate(on)}',
                      style: AppListing.noteDate(text),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// At the top of an ad that nobody can buy from any more.
class ListingStateNote extends StatelessWidget {
  final bool sold;

  const ListingStateNote({super.key, required this.sold});

  @override
  Widget build(BuildContext context) => Container(
    padding: AppListing.notePad,
    decoration: BoxDecoration(
      color: sold ? AppListing.tile(context.colors) : context.colors.dangerWash,
      borderRadius: AppListing.tileR,
    ),
    child: Text(
      sold
          ? 'This phone has been sold.'
          : 'This ad is hidden by iCON. Contact support if you think this is a mistake.',
      style: AppListing.noteWords(
        context.text,
        sold ? AppMarket.ink(context.text) : context.colors.danger,
      ),
    ),
  );
}
