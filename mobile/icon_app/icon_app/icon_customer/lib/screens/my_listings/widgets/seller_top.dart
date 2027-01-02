import 'package:flutter/material.dart';

import '../../../common/widgets/person.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../shell/widgets/sky_count_button.dart';
import '../../shell/widgets/sky_sheet_page.dart';

/// "Chats", and "Chats, 2 to answer" while buyers are waiting.
String chatsWords(int waiting) =>
    waiting > 0 ? 'Chats, $waiting to answer' : 'Chats';

/// The round button to the chats at the top, with how many wait for an answer.
class SellerChatsButton extends StatelessWidget {
  final int waiting;
  final VoidCallback onTap;

  /// It stands on the page itself and not on a sky.
  final bool onPage;

  const SellerChatsButton({
    super.key,
    required this.waiting,
    required this.onTap,
    this.onPage = false,
  });

  @override
  Widget build(BuildContext context) => SkyCountButton(
    glyph: AppGlyph.message,
    count: waiting,
    label: chatsWords(waiting),
    onTap: onTap,
    onPage: onPage,
  );
}

/// Who is selling: the first letter, the name, and whether the phone number has
/// been checked.
class SellerProfile extends StatelessWidget {
  final Map<String, dynamic>? user;

  /// How many ads are on sale. Null while the server has not said.
  final int? active;

  /// On the sky. Null on the page.
  final SkyInk? ink;

  const SellerProfile({
    super.key,
    required this.user,
    required this.active,
    this.ink,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final active = this.active;
    final name = '${user?['name'] ?? ''}'.trim();
    final shown = name.isEmpty ? 'Marketplace seller' : name;
    // A number that was only typed in is not a verified one. An older server
    // does not say, and there every number has had a code.
    final verified = switch (user?['phone_verified']) {
      final bool said => said,
      _ => '${user?['phone'] ?? ''}'.trim().isNotEmpty,
    };
    final ink = this.ink;
    final words = ink?.words ?? AppMarket.ink(text);
    final quiet =
        ink?.words.withValues(alpha: AppRepair.stepQuiet) ??
        AppMarket.quiet(text);

    final dark = ink != null && !ink.light;

    return MergeSemantics(
      child: Row(
        children: [
          InitialDisc(
            name: name,
            size: AppSeller.avatar,
            icon: AppSeller.avatarIcon,
            letter: AppSeller.letter,
            onDark: dark,
          ),
          const SizedBox(width: AppSeller.profileGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PersonName(shown, style: AppSeller.name(text, words)),
                const SizedBox(height: AppSeller.lineTop),
                if (verified || active != null)
                  Text.rich(
                    TextSpan(
                      children: [
                        if (verified) ...[
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                right: AppSeller.tickGap,
                              ),
                              child: AppIcon(
                                AppGlyph.check,
                                size: AppSeller.tick,
                                color: dark ? ink.marks : AppMarket.papers,
                              ),
                            ),
                          ),
                          const TextSpan(text: 'Phone verified'),
                          if (active != null) const TextSpan(text: ' · '),
                        ],
                        // Its two words stay together on a line.
                        if (active != null)
                          TextSpan(
                            text: active == 0
                                ? 'New\u00A0seller'
                                : '$active\u00A0active',
                          ),
                      ],
                    ),
                    style: AppSeller.line(text, quiet),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
