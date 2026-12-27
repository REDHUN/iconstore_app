import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:icon_customer/common/widgets/marketplace_widgets.dart';
import 'package:icon_customer/screens/listing_details/widgets/listing_gallery.dart';
import 'package:icon_customer/screens/listing_details/widgets/listing_top_bar.dart';
import 'package:icon_customer/screens/login/login_screen.dart';
import 'package:icon_customer/screens/market/widgets/market_blocks.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';
import '../../support/listing.dart';

Finder _button(String label) => find.byWidgetPredicate(
  (w) => w is AppPressable && w.semanticLabel == label,
);

Finder _glyph(AppGlyph glyph) =>
    find.byWidgetPredicate((w) => w is AppIcon && w.glyph == glyph);

Finder _decorated(bool Function(BoxDecoration ground) test) =>
    find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          test(w.decoration as BoxDecoration),
    );

final _dots = _decorated((ground) => ground.color == AppListing.dotsGround);
final _veil = _decorated((ground) => ground.gradient == AppListing.veil);

final _bar = find.byType(ListingTopBar);

Finder _inBar(Finder what) => find.descendant(of: _bar, matching: what);

/// How strongly the price stands in the bar.
double _barWords(WidgetTester tester) => tester
    .widget<AnimatedOpacity>(
      find
          .ancestor(
            of: _inBar(find.text('₹28,000')),
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    )
    .opacity;

/// The photo as it is drawn.
Finder get _photo => find.descendant(
  of: find.byType(ListingGallery),
  matching: find.byType(Image),
);

Future<void> _scroll(WidgetTester tester, double by) async {
  await tester.drag(find.byType(CustomScrollView), Offset(0, -by));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

/// Brings [what] on the page into sight.
Future<void> _show(WidgetTester tester, Finder what) async {
  await tester.ensureVisible(what);
  await tester.pump(const Duration(milliseconds: 400));
}

/// The login page never comes to rest: small things float on it.
Future<void> _expectLogin(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  expect(find.byType(LoginScreen), findsOneWidget);
}

void main() {
  setUpAll(loadAppFonts);

  group('the photo', () {
    testWidgets('from the catalogue stands whole on the blue', (tester) async {
      await pumpListing(tester, fullAd(), clock: 42);
      expect(tester.widget<Image>(_photo).fit, BoxFit.fill);
      // The phone is 16 of the 24 points of the file high.
      final file = tester.getRect(_photo);
      expect(file.height * 16 / 24, moreOrLessEquals(AppListing.phone));
      final foot = file.top + file.height * 20 / 24;
      final sheet = tester.getRect(find.byType(ListingGallery)).bottom;
      expect(foot, moreOrLessEquals(sheet - AppListing.phoneFoot));
      expect(_veil, findsNothing);
    });

    testWidgets('of a seller fills the area, with white behind the clock', (
      tester,
    ) async {
      await pumpListing(
        tester,
        fullAd({
          'images': photosOf([sellers]),
        }),
        clock: 42,
      );
      expect(tester.widget<Image>(_photo).fit, BoxFit.cover);
      expect(
        tester.getSize(_photo),
        tester.getSize(find.byType(ListingGallery)),
      );
      expect(_veil, findsOneWidget);
      expect(tester.getTopLeft(_veil), Offset.zero);
      expect(tester.getSize(_veil).height, greaterThan(42));
    });

    testWidgets('has no dots when it is the only one', (tester) async {
      await pumpListing(tester, fullAd());
      expect(_dots, findsNothing);
      expect(find.bySemanticsLabel(RegExp('^Photo of iPhone 13')), findsOne);
    });

    testWidgets('has dots over the sheet when there are more', (tester) async {
      await pumpListing(
        tester,
        fullAd({
          'images': photosOf([catalogue, sellers]),
        }),
      );
      expect(_dots, findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Photo 1 of 2 of')), findsOne);
      final sheet =
          tester.getRect(find.byType(ListingGallery)).bottom -
          AppListing.overlap;
      expect(tester.getRect(_dots).bottom, sheet - AppListing.dotsFoot);
      expect(_veil, findsNothing);

      // The white over the photo belongs to the second one only.
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await waitForPhoto(tester, sellers);
      expect(find.bySemanticsLabel(RegExp('^Photo 2 of 2 of')), findsOne);
      expect(_veil, findsOneWidget);
    });

    testWidgets('is a drawn phone when there is none', (tester) async {
      await pumpListing(tester, fullAd({'images': null}));
      expect(find.byType(PhoneMock), findsOneWidget);
      expect(_dots, findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('the bar', () {
    testWidgets('has the price and the name only after scrolling', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpListing(tester, fullAd());
      expect(_barWords(tester), 0);
      expect(find.bySemanticsLabel('₹28,000'), findsOne);

      await _scroll(tester, 500);
      expect(_barWords(tester), 1);
      expect(_inBar(find.text('iPhone 13, 128 GB, Midnight')), findsOneWidget);

      await _scroll(tester, -500);
      expect(_barWords(tester), 0);
      semantics.dispose();
    });

    testWidgets('asks for the login before it saves', (tester) async {
      final shop = await pumpListing(tester, fullAd());
      await tester.tap(find.byType(SaveHeart));
      await _expectLogin(tester);
      expect(shop.asked, isEmpty);
    });

    testWidgets('asks for the login before a report', (tester) async {
      final shop = await pumpListing(tester, fullAd());
      await tester.tap(_inBar(_button('Report')));
      await _expectLogin(tester);
      expect(shop.asked, isEmpty);
    });

    testWidgets('saves and reports for a customer who is logged in', (
      tester,
    ) async {
      final shop = await pumpListing(tester, fullAd(), loggedIn: true);
      await tester.tap(find.byType(SaveHeart));
      await tester.pump(const Duration(seconds: 1));
      expect(shop.asked, ['saved true']);

      await _show(tester, _button('Report this ad'));
      await tester.tap(_button('Report this ad'));
      await tester.pumpAndSettle();
      expect(find.text('iCON reviews every report.'), findsOneWidget);
      await tester.tap(_button('Wrong price or details'));
      await tester.pumpAndSettle();
      expect(shop.asked.last, 'Wrong price or details');
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('the details', () {
    testWidgets('are two in a row, without the brand', (tester) async {
      await pumpListing(tester, fullAd());
      for (final word in [
        'Condition',
        'Good',
        'RAM / storage',
        '128 GB',
        'Phone age',
        '2 to 3 years',
        'Model',
        'Apple iPhone 13',
      ]) {
        expect(find.text(word), findsOneWidget, reason: word);
      }
      expect(find.text('Brand'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Condition')).dy,
        tester.getTopLeft(find.text('RAM / storage')).dy,
      );
    });

    testWidgets('leave out an age that is not known', (tester) async {
      await pumpListing(tester, fullAd({'age': null}));
      expect(find.text('Phone age'), findsNothing);
      expect(find.text('null'), findsNothing);
      // The last tile is then as wide as two.
      final tile = find
          .ancestor(of: find.text('Model'), matching: find.byType(Container))
          .first;
      expect(tester.getSize(tile).width, 412 - AppSpacing.page * 2);
    });

    testWidgets('name the brand when there is no model', (tester) async {
      await pumpListing(tester, fullAd({'model': null}));
      expect(find.text('Model'), findsNothing);
      expect(find.text('Brand'), findsOneWidget);
      expect(find.text('Apple'), findsOneWidget);
    });

    testWidgets('are green with a bill and no box', (tester) async {
      await pumpListing(tester, fullAd({'has_box': false}));
      expect(find.text('Yes'), findsOneWidget);
      expect(find.text('No'), findsOneWidget);
      final bill = tester.getCenter(find.text('Original bill')).dx;
      expect(tester.getCenter(find.text('Yes')).dx, lessThan(206));
      expect(bill, lessThan(206));
      expect(tester.getCenter(find.text('No')).dx, greaterThan(206));
      expect(
        _decorated((ground) => ground.color == AppListing.papersGround),
        findsOneWidget,
      );
    });

    testWidgets('are not green with neither', (tester) async {
      await pumpListing(tester, fullAd({'has_bill': false, 'has_box': false}));
      expect(find.text('Yes'), findsNothing);
      expect(find.text('No'), findsNWidgets(2));
      expect(
        _decorated((ground) => ground.color == AppListing.papersGround),
        findsNothing,
      );
      expect(_glyph(AppGlyph.check), findsNWidgets(3)); // Buy safely
    });

    testWidgets('have no heading for a description that is empty', (
      tester,
    ) async {
      await pumpListing(tester, fullAd({'description': ' '}));
      expect(find.text('Description'), findsNothing);
      expect(find.text('Details'), findsOneWidget);
    });
  });

  group('the buttons', () {
    testWidgets('are Call, WhatsApp and the chat', (tester) async {
      await pumpListing(tester, fullAd());
      expect(_button('Call the seller'), findsOneWidget);
      expect(_button('WhatsApp'), findsOneWidget);
      expect(find.text('Chat with seller'), findsOneWidget);
    });

    testWidgets('leave WhatsApp out when the seller does not allow it', (
      tester,
    ) async {
      await pumpListing(
        tester,
        fullAd({
          'contact': {'whatsapp': false},
        }),
      );
      expect(_button('WhatsApp'), findsNothing);
      expect(_button('Call the seller'), findsOneWidget);
      expect(find.text('Chat with seller'), findsOneWidget);
    });

    testWidgets('ask for the login first', (tester) async {
      await pumpListing(tester, fullAd());
      await tester.tap(find.text('Chat with seller'));
      await _expectLogin(tester);
    });
  });

  group('the other kinds of ad', () {
    testWidgets('a sold one says so and has no buttons', (tester) async {
      await pumpListing(tester, fullAd({'state': 'sold'}));
      expect(find.text('This phone has been sold.'), findsOneWidget);
      expect(_button('Call the seller'), findsNothing);
      expect(_button('WhatsApp'), findsNothing);
      expect(find.text('Chat with seller'), findsNothing);
    });

    testWidgets('an inspected one shows what iCON staff wrote', (tester) async {
      await pumpListing(
        tester,
        fullAd({
          'is_inspected': true,
          'inspected_on': '2026-12-20',
          'inspection_note': 'Battery 89%.',
        }),
      );
      expect(find.text('iCON inspected'), findsOneWidget);
      expect(find.text('Battery 89%.'), findsOneWidget);
      expect(find.textContaining('Checked on'), findsOneWidget);
    });

    testWidgets('my own has the counts and my buttons', (tester) async {
      final shop = await pumpListing(tester, fullAd(myOwn), loggedIn: true);
      for (final word in ['128', '3', '6', 'Views', 'Saves', 'Contacted']) {
        expect(find.text(word), findsOneWidget, reason: word);
      }
      expect(find.text('You'), findsOneWidget);
      expect(find.text('Anu'), findsNothing);
      expect(find.byType(SaveHeart), findsNothing);
      expect(_glyph(AppGlyph.flag), findsNothing);
      expect(find.byType(MarketSafetyCard), findsNothing);
      expect(find.text('Chat with seller'), findsNothing);
      expect(_button('Edit'), findsOneWidget);

      await tester.tap(find.text('Mark as sold'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(shop.asked, ['sold']);
      expect(find.text('This phone has been sold.'), findsOneWidget);
      expect(find.text('Relist ad'), findsOneWidget);

      // It asks before it removes.
      await tester.tap(_button('Remove ad'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Remove this ad?'), findsOneWidget);
      expect(shop.asked, ['sold']);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('a hidden one of mine has no buttons', (tester) async {
      await pumpListing(tester, fullAd({...myOwn, 'state': 'hidden'}));
      expect(find.textContaining('hidden by iCON'), findsOneWidget);
      expect(_button('Edit'), findsNothing);
      expect(find.text('Mark as sold'), findsNothing);
    });
  });

  testWidgets('without an answer there is a way back and what went wrong', (
    tester,
  ) async {
    await pumpListing(tester, fullAd(), fails: 'No internet connection');
    expect(find.text('No internet connection'), findsOneWidget);
    expect(_button('Back'), findsOneWidget);
    expect(find.byType(SaveHeart), findsNothing);
    expect(find.text('Chat with seller'), findsNothing);
  });

  group('fits', () {
    const long = {
      'title':
          'Samsung Galaxy S24 Ultra 5G Enterprise Edition, 12 GB + 512 GB, '
          'Titanium Violet',
      'model': 'Samsung Galaxy S24 Ultra 5G Enterprise Edition',
      'storage': '12 GB / 512 GB',
      'price': 128999,
      'place_label': 'Thiruvananthapuram, Kerala, India',
    };
    for (final (name, size, text) in [
      ('a small phone', const Size(360, 640), 1.0),
      ('a small phone with very large words', const Size(360, 640), 2.0),
      ('a large phone', const Size(480, 1040), 1.0),
      ('a phone on its side', const Size(915, 412), 1.0),
      ('a phone on its side with very large words', const Size(915, 412), 2.0),
    ]) {
      for (final (whose, more) in [('an ad', long), ('my ad', myOwn)]) {
        testWidgets('$whose on $name', (tester) async {
          await pumpListing(
            tester,
            fullAd({...long, ...more}),
            size: size,
            text: text,
            clock: 24,
          );
          expect(tester.takeException(), isNull);
          expect(tester.getRect(_button('Back')).top, greaterThanOrEqualTo(24));
          for (var i = 0; i < 6; i++) {
            await _scroll(tester, 400);
            expect(tester.takeException(), isNull);
          }
        });
      }
    }
  });
}
