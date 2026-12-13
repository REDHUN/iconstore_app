import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/design/icon_merchandising.dart';
import 'package:icon_customer/common/widgets/design/icon_navigation.dart';
import 'package:icon_customer/common/widgets/design/icon_primitives.dart';
import 'package:icon_customer/core/motion.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/theme/app_tokens.dart';

void main() {
  group('one source per colour', () {
    // Four names reach the same hex. That is fine — the screens written before
    // the design system reference the old ones in a few hundred places — but
    // they must never be able to disagree.
    test('every alias of a brand colour resolves to the same value', () {
      expect(AppColors.primary, AppTokens.primary);
      expect(IconPalette.primary, AppTokens.primary);
      expect(IconColors.storeBrand, AppTokens.primary);
      expect(IconBrand.primary, AppTokens.primary);

      expect(AppColors.border, AppTokens.border);
      expect(IconPalette.border, AppTokens.border);
      expect(IconColors.border, AppTokens.border);
      expect(IconBrand.border, AppTokens.border);

      expect(AppColors.accentSoft, AppTokens.accentSoft);
      expect(AppColors.onAccent, AppTokens.onAccent);
      expect(IconPalette.textSecondary, AppTokens.textMuted);
    });

    test('the brand colours are the ones the design system names', () {
      // Pinned so a stray edit to a hex has to be deliberate.
      expect(AppTokens.primary, const Color(0xFF0E3B2C));
      expect(AppTokens.accent, const Color(0xFFD7F171));
      expect(AppTokens.background, const Color(0xFFFFFFFF));
      expect(AppTokens.text, const Color(0xFF111412));
      expect(AppTokens.textMuted, const Color(0xFF5F6B64));
      expect(AppTokens.border, const Color(0xFFE6E9E3));
    });
  });

  group('one scale per measure', () {
    test('the type scale holds its roles', () {
      expect(IconType.section.fontSize, inInclusiveRange(20, 22));
      expect(IconType.product.fontSize, inInclusiveRange(14, 16));
      expect(IconType.price.fontSize, inInclusiveRange(18, 20));
      expect(IconType.body.fontSize, 14);
      expect(IconType.caption.fontSize, inInclusiveRange(12, 13));
      expect(IconType.captionSm.fontSize, 11.5);
      expect(IconType.badge.fontSize, inInclusiveRange(11, 12));
    });

    test('the spacing scale is the 4dp one, and the screen gutter is 16', () {
      expect(
        [
          IconSpace.xs,
          IconSpace.sm,
          IconSpace.md,
          IconSpace.lg,
          IconSpace.xl,
          IconSpace.xxl,
        ],
        [4.0, 8.0, 12.0, 16.0, 20.0, 24.0],
      );
      expect(IconSpace.screen, 16.0);
      expect(IconSpace.section, 24.0);
    });

    test('there is one minimum touch target, and it clears both platforms', () {
      // AppTokens used to carry a second one at 44, which is iOS's floor but
      // under Android's. 48 clears both.
      expect(IconSize.minTap, 48.0);
    });
  });

  group('the home page sits on one gutter', () {
    testWidgets('the trust strip lines up with the section headings above it', (
      tester,
    ) async {
      // The strip was the one section on a 20dp gutter while every other
      // section on the page sat on 16 — invisible alone, obvious when you
      // scroll from one to the next.
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: const Scaffold(
            body: Column(
              children: [
                IconSectionHeader('Quality you can trust'),
                IconTrustIndicator(
                  items: [
                    {'icon': 'warranty', 'label': '12-month warranty'},
                    {'icon': 'delivery', 'label': 'Free delivery'},
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      final heading = tester.getRect(find.text('Quality you can trust'));
      final strip = tester.getRect(find.text('12-month warranty'));
      // The strip's own card is inset by the gutter; its text then sits inside
      // the card's padding, so compare the card rather than the words.
      final card = tester.getRect(
        find
            .descendant(
              of: find.byType(IconTrustIndicator),
              matching: find.byType(Container),
            )
            .first,
      );

      expect(card.left, IconSpace.screen);
      expect(heading.left, IconSpace.screen);
      expect(strip.left, greaterThan(card.left));
    });
  });

  group('brand typography', () {
    testWidgets('the header title is set in caps, and still read as a word', (
      tester,
    ) async {
      // The logo image carries the "iCON" wordmark and the header drops that
      // prefix from the text, so what is left is set in caps as part of the
      // lockup. A screen reader gets the word, not five letters.
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: const Scaffold(body: IconAppHeader(title: 'iCON Store')),
        ),
      );
      await tester.pump();

      expect(find.text('STORE'), findsOneWidget);

      final handle = tester.ensureSemantics();
      expect(
        find.bySemanticsLabel('Store'),
        findsOneWidget,
        reason: 'the caps must not reach the screen reader',
      );
      handle.dispose();
    });
  });

  group('the home page has one vertical rhythm', () {
    test('a section with no padding of its own leaves a 24dp gap', () {
      // Each section pads itself top and bottom, so two adjacent ones put
      // twice the default between them. This used to be 8 — a 16dp rhythm on
      // the live server-driven page against 24 on the fallback, so the same
      // screen scrolled differently depending on which endpoint answered.
      const config = HomeSectionConfig();
      expect(config.paddingTop, HomeSectionConfig.defaultPaddingVertical);
      expect(
        config.paddingTop + config.paddingBottom,
        IconSpace.section,
        reason: 'the default section gap is no longer IconSpace.section',
      );
    });

    test('a section the admin configured keeps what the admin set', () {
      // Server-driven configuration is not second-guessed: the default applies
      // only where nothing was set.
      final config = HomeSectionConfig.fromJson({
        'padding': {'top': 40, 'bottom': 4, 'horizontal': 24},
      });
      expect(config.paddingTop, 40);
      expect(config.paddingBottom, 4);
      expect(config.paddingHorizontal, 24);
    });

    test('a partly configured section defaults only what is missing', () {
      final config = HomeSectionConfig.fromJson({
        'padding': {'top': 32},
      });
      expect(config.paddingTop, 32);
      expect(config.paddingBottom, HomeSectionConfig.defaultPaddingVertical);
    });
  });

  group('motion stays inside the band', () {
    test('ordinary transitions are 150-300ms', () {
      for (final d in [Motion.micro, Motion.screen, Motion.card]) {
        expect(d.inMilliseconds, inInclusiveRange(150, 300));
      }
      // Press feedback is deliberately below the floor: it has to read as a
      // consequence of the finger, not as an animation.
      expect(Motion.feedback.inMilliseconds, lessThan(150));
    });

    test('a staggered grid finishes inside a second', () {
      final last = Motion.delayFor(20) + Motion.card;
      expect(last.inMilliseconds, lessThan(1000));
    });
  });
}
