import 'package:flutter/material.dart';

import '../../theme/theme.dart';

/// What a notice is telling you.
enum NoticeTone {
  /// Neutral information: how a step works, what happens next.
  info,

  /// Something the shopper should know before they go on: a combination
  /// that has sold out, an offer that expires.
  warning,

  /// The phone chosen cannot be bought at the moment.
  soldOut,

  /// Something has gone wrong, or is not allowed.
  danger,
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A one-paragraph inline notice: a glyph, a sentence, a wash behind both.
///
/// A wash and a glyph, never a border, so a notice reads as a note left on the
/// page rather than as another card competing with the real ones. The tone
/// carries the colour; the sentence carries the meaning, and must still make
/// sense read aloud with no colour at all.
/// ─────────────────────────────────────────────────────────────────────────────
class AppNotice extends StatelessWidget {
  final String message;
  final NoticeTone tone;

  /// Overrides the tone's own glyph.
  final IconData? icon;

  const AppNotice(
    this.message, {
    super.key,
    this.tone = NoticeTone.info,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (wash, ink, glyph) = switch (tone) {
      NoticeTone.info => (
        colors.surfaceMuted,
        colors.textSecondary,
        Icons.info_outline_rounded,
      ),
      NoticeTone.warning => (
        colors.warningWash,
        colors.warning,
        Icons.error_outline_rounded,
      ),
      NoticeTone.soldOut => (
        colors.accentWash,
        colors.accent,
        Icons.info_outline_rounded,
      ),
      NoticeTone.danger => (
        colors.dangerWash,
        colors.danger,
        Icons.report_gmailerrorred_rounded,
      ),
    };

    return Semantics(
      liveRegion: tone != NoticeTone.info,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: BoxDecoration(color: wash, borderRadius: AppRadius.smallR),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon ?? glyph, size: AppSize.icon, color: ink),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: Text(
                message,
                style: context.text.bodySmall.copyWith(color: ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
