import 'dart:async';
import 'dart:convert';
import 'dart:ui' show CheckedState;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/animations/animated_success_view.dart';
import 'package:icon_customer/common/widgets/listing_picture.dart';
import 'package:icon_customer/core/api.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/app_glyph.dart';
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

import '../../support/components.dart';
import '../../support/market.dart' show marketPhoto;
import '../../support/new_ad.dart';

/// A camera that takes the same photo every time.
class _Camera extends ImagePickerPlatform {
  final asked = <(ImageSource, double?, double?, int?)>[];

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    asked.add((
      source,
      options.maxWidth,
      options.maxHeight,
      options.imageQuality,
    ));
    return XFile.fromData(marketPhoto);
  }
}

void main() {
  setUpAll(loadAppFonts);

  late FakeAds ads;
  setUp(() => ads = FakeAds());

  final photo = base64Encode(marketPhoto);

  Finder said(String words) => find.bySemanticsLabel(words);

  /// The field that a screen reader calls [name], and not what is wrong with it.
  Finder field(String name) => find.descendant(
    of: find.byWidgetPredicate(
      (w) =>
          w is Semantics &&
          w.child is TextField &&
          '${w.properties.label}'.split(', ').first == name,
    ),
    matching: find.byType(TextField),
  );

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.pump();
    await tester.tap(what);
    await settleAd(tester);
  }

  Future<void> write(WidgetTester tester, String name, String words) async {
    await tester.enterText(field(name), words);
    await settleAd(tester);
  }

  String written(WidgetTester tester, String name) =>
      tester.widget<TextField>(field(name)).controller!.text;

  Future<void> next(WidgetTester tester) => tap(tester, said('Continue'));
  Future<void> post(WidgetTester tester) => tap(tester, said('Post my ad'));
  Future<void> save(WidgetTester tester) => tap(tester, said('Save changes'));
  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await settleAd(tester);
  }

  bool onStep(int step) => said(
    'Step $step of 3, '
    '${const ['Photos and phone', 'Condition', 'Price and contact'][step - 1]}',
  ).evaluate().isNotEmpty;

  /// The first step, with what an ad cannot do without.
  Future<void> firstStep(WidgetTester tester) async {
    adOf(tester).addPhotos([newPhoto(), newPhoto()]);
    await settleAd(tester);
    await tap(
      tester,
      said('Choose model (optional), Helps buyers find your ad'),
    );
    await tap(tester, said('Apple iPhone 13'));
    await tap(tester, said('6 / 128 GB'));
  }

  /// A full ad, up to the last button.
  Future<void> fill(WidgetTester tester) async {
    await firstStep(tester);
    await next(tester);
    await tap(tester, said('Good, Light signs of use. Everything works.'));
    await tap(tester, said('2–3 years'));
    await tap(tester, said('Original bill available'));
    await next(tester);
    await write(tester, 'Price', '28000');
    await write(tester, 'Description', ' Battery 88%\nNo scratches ');
    adOf(tester).setPlace(kerala);
    await settleAd(tester);
    await tap(tester, said('Buyers can WhatsApp me'));
  }

  // What the page with one long form sent for the same ad.
  final whole = {
    'title': 'Apple iPhone 13, 6 / 128 GB',
    'price': 28000,
    'condition': 'good',
    'model_id': 7,
    'storage': '6 / 128 GB',
    'age': '2–3 years',
    'has_bill': true,
    'has_box': false,
    'description': 'Battery 88%\nNo scratches',
    'lat': 9.4981,
    'lng': 76.3388,
    'place_id': 'p1',
    'city': 'Alappuzha',
    'phone': '9876543210',
    'whatsapp': false,
    'images': [
      {'data': photo},
      {'data': photo},
    ],
  };
  final changed = {
    'title': 'My phone',
    'price': 21500,
    'condition': 'fair',
    'model_id': 7,
    'storage': '8 / 128 GB',
    'age': null,
    'has_bill': true,
    'has_box': false,
    'description': '',
    'lat': 9.5,
    'lng': 76.3,
    'city': 'Alappuzha',
    'phone': '9876543210',
    'whatsapp': true,
    'images': [
      {'id': 11},
      {'id': 12},
    ],
  };

  group('what is sent', () {
    testWidgets('a full ad, as before', (tester) async {
      final answer = await pumpAd(tester, ads: ads);
      await fill(tester);
      expect(written(tester, 'Price'), '28,000');
      expect(written(tester, 'Mobile number *'), '98765 43210');
      await post(tester);
      expect(ads.sent.single.$1, isNull);
      expect(ads.sent.single.$2, whole);

      expect(find.byType(AnimatedSuccessView), findsOneWidget);
      expect(find.text('\u20b928,000'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.text('View listing'));
      await settleAd(tester);
      expect(find.byType(AnimatedSuccessView), findsNothing);
      expect(answer.closed, isTrue);
    });

    testWidgets('an ad that is changed, as before', (tester) async {
      final answer = await pumpAd(tester, ads: ads, listing: wholeAd());
      await save(tester);
      expect(ads.sent.single.$1, 5);
      expect(ads.sent.single.$2, changed);
      expect(answer.saved, isTrue);
      expect(find.text('Ad updated'), findsOneWidget);
    });

    testWidgets('what the server refuses is said, and nothing is lost', (
      tester,
    ) async {
      ads.refuses = ApiException('You have too many ads.', code: 'limit');
      await pumpAd(tester, ads: ads);
      await fill(tester);
      await post(tester);
      expect(find.text('You have too many ads.'), findsOneWidget);
      expect(onStep(3), isTrue);
      ads.refuses = null;
      await tester.pump(const Duration(seconds: 5));
      await settleAd(tester);
      await post(tester);
      expect(ads.sent.last.$2, whole);
    });
  });

  group('the steps', () {
    testWidgets('going back and forth keeps everything', (tester) async {
      await pumpAd(tester, ads: ads);
      await fill(tester);
      await back(tester);
      expect(onStep(2), isTrue);
      await tap(tester, said('Back'));
      expect(onStep(1), isTrue);
      expect(said('Cover photo'), findsOneWidget);
      expect(said('Photo 2 of 2'), findsOneWidget);
      expect(written(tester, 'Ad title *'), 'Apple iPhone 13, 6 / 128 GB');
      await next(tester);
      await next(tester);
      await post(tester);
      expect(ads.sent.single.$2, whole);
    });

    testWidgets('each opens at its top, and is said', (tester) async {
      await pumpAd(tester, size: const Size(412, 700));
      await firstStep(tester);
      tester.takeAnnouncements();
      await next(tester);
      expect(
        tester.takeAnnouncements().map((a) => a.message),
        contains('Step 2 of 3, Condition'),
      );
      expect(tester.getTopLeft(find.text('Condition *')).dy, lessThan(200));
      await back(tester);
      expect(tester.getTopLeft(find.text('Photos')).dy, lessThan(200));
    });

    testWidgets('the name and the line under it', (tester) async {
      await pumpAd(tester);
      expect(find.text('Sell your phone'), findsOneWidget);
      expect(
        find.text('Free ad · buyers contact you directly'),
        findsOneWidget,
      );
      await back(tester);

      await pumpAd(tester, listing: wholeAd());
      expect(find.text('Edit your ad'), findsOneWidget);
      expect(find.text('Free ad · buyers contact you directly'), findsNothing);
      for (final step in [1, 2]) {
        expect(onStep(step), isTrue);
        expect(said('Save changes'), findsOneWidget);
        await next(tester);
      }
      expect(said('Save changes'), findsOneWidget);
      expect(said('Continue'), findsNothing);
    });
  });

  group('what is missing', () {
    testWidgets('nothing is red before the button is pressed', (tester) async {
      await pumpAd(tester);
      await write(tester, 'Ad title *', 'abc');
      await write(tester, 'Ad title *', '');
      expect(find.text('Add a short title'), findsNothing);
      expect(find.text('Add at least one photo of your phone'), findsNothing);
    });

    testWidgets('each on its own step, until it is put right', (tester) async {
      await pumpAd(tester, ads: ads, user: const {});
      tester.takeAnnouncements();
      await next(tester);
      expect(onStep(1), isTrue);
      expect(tester.takeAnnouncements().map((a) => a.message), [
        'Add at least one photo of your phone',
      ]);
      expect(find.text('Add a short title'), findsOneWidget);
      adOf(tester).addPhotos([newPhoto()]);
      await settleAd(tester);
      expect(find.text('Add at least one photo of your phone'), findsNothing);
      await write(tester, 'Ad title *', 'My phone');
      expect(find.text('Add a short title'), findsNothing);
      await next(tester);

      await next(tester);
      expect(onStep(2), isTrue);
      expect(find.text('Choose the condition of your phone'), findsOneWidget);
      await tap(tester, said('Good, Light signs of use. Everything works.'));
      expect(find.text('Choose the condition of your phone'), findsNothing);
      await next(tester);

      await post(tester);
      expect(find.text('Enter your price'), findsOneWidget);
      expect(find.text('Pick where the phone is'), findsNWidgets(2));
      expect(find.text('Enter a valid 10 digit number'), findsOneWidget);
      await write(tester, 'Price', '1000001');
      expect(find.text('Price looks too high'), findsOneWidget);
      await write(tester, 'Price', '1000000');
      expect(find.text('Price looks too high'), findsNothing);
      expect(written(tester, 'Price'), '10,00,000');
      await write(tester, 'Mobile number *', '5876543210');
      expect(find.text('Enter a valid 10 digit number'), findsOneWidget);
      await write(tester, 'Mobile number *', '9876543210');
      expect(find.text('Enter a valid 10 digit number'), findsNothing);
      expect(ads.sent, isEmpty);
      adOf(tester).setPlace(kerala);
      await settleAd(tester);
      expect(find.text('Pick where the phone is'), findsNothing);
      await post(tester);
      expect(ads.sent, hasLength(1));
    });

    testWidgets('from the last step: the step of the first opens', (
      tester,
    ) async {
      await pumpAd(tester, ads: ads, size: const Size(360, 640));
      adOf(tester).openStep(3);
      await settleAd(tester);
      tester.takeAnnouncements();
      await post(tester);
      expect(onStep(1), isTrue);
      expect(tester.takeAnnouncements().map((a) => a.message), [
        'Step 1 of 3, Photos and phone. '
            'Add at least one photo of your phone',
      ]);
      expect(
        find.text('Add at least one photo of your phone').hitTestable(),
        findsOneWidget,
      );

      // Only the title is left: it scrolls into view.
      final vm = adOf(tester)
        ..addPhotos([newPhoto()])
        ..openStep(3);
      await settleAd(tester);
      await post(tester);
      expect(onStep(1), isTrue);
      expect(find.text('Add a short title').hitTestable(), findsOneWidget);

      vm.titleController.text = 'My phone';
      vm.openStep(3);
      await settleAd(tester);
      await post(tester);
      expect(onStep(2), isTrue);
      expect(
        find.text('Choose the condition of your phone').hitTestable(),
        findsOneWidget,
      );
      expect(ads.sent, isEmpty);
    });

    testWidgets('a field says what is wrong with it', (tester) async {
      await pumpAd(tester);
      await next(tester);
      expect(
        find.bySemanticsLabel(RegExp('^Ad title \\*, Add a short title')),
        findsOneWidget,
      );
    });

    testWidgets('an ad that is changed is checked whole from its first step', (
      tester,
    ) async {
      await pumpAd(
        tester,
        ads: ads,
        listing: wholeAd({
          'contact': {'phone': '12', 'whatsapp': true},
        }),
      );
      await save(tester);
      expect(onStep(3), isTrue);
      expect(find.text('Enter a valid 10 digit number'), findsOneWidget);
      expect(ads.sent, isEmpty);
    });
  });

  group('photos', () {
    testWidgets('the cover and removing one', (tester) async {
      await pumpAd(tester, ads: ads, listing: wholeAd());
      await tap(tester, said('Cover photo'));
      expect(find.text('This photo'), findsOneWidget);
      expect(find.text('Use as the cover'), findsNothing);
      await tap(tester, said('Close'));

      await tap(tester, said('Photo 2 of 2'));
      await tap(tester, said('Use as the cover'));
      await save(tester);
      expect(ads.sent.single.$2['images'], [
        {'id': 12},
        {'id': 11},
      ]);
    });

    testWidgets('are removed from the sheet and with the cross', (
      tester,
    ) async {
      await pumpAd(tester);
      adOf(tester).addPhotos([newPhoto(), newPhoto(), newPhoto()]);
      await settleAd(tester);
      expect(find.text('3 of 6'), findsOneWidget);
      final third = adOf(tester).photos[2];
      await tap(tester, said('Photo 2 of 3'));
      await tap(tester, said('Remove'));
      expect(adOf(tester).photos.last, same(third));
      await tap(tester, said('Remove photo 1'));
      expect(adOf(tester).photos.single, same(third));
      expect(find.text('1 of 6'), findsOneWidget);
      expect(find.text('Cover'), findsOneWidget);
    });

    testWidgets('a seventh is left out', (tester) async {
      await pumpAd(tester);
      expect(said('Add photos'), findsOneWidget);
      adOf(tester).addPhotos([for (var i = 0; i < 7; i++) newPhoto()]);
      await settleAd(tester);
      expect(adOf(tester).photos, hasLength(6));
      expect(find.text('6 of 6'), findsOneWidget);
      expect(said('Add more'), findsNothing);
      expect(
        find.byWidgetPredicate((w) => w is AppIcon && w.glyph == AppGlyph.plus),
        findsNothing,
      );
    });

    testWidgets('come from the camera, from any free box', (tester) async {
      final before = ImagePickerPlatform.instance;
      final camera = ImagePickerPlatform.instance = _Camera();
      addTearDown(() => ImagePickerPlatform.instance = before);
      await pumpAd(tester);
      await tester.tap(
        find
            .byWidgetPredicate((w) => w is AppIcon && w.glyph == AppGlyph.plus)
            .last,
      );
      await settleAd(tester);
      expect(find.text('Up to 6 photos'), findsOneWidget);
      await tester.tap(said('Take a photo'));
      await settleAd(tester);
      expect(camera.asked, [(ImageSource.camera, 1600.0, 1600.0, 80)]);
      expect(adOf(tester).photos.single.bytes, marketPhoto);
    });

    testWidgets('one that cannot be read shows a box and can be removed', (
      tester,
    ) async {
      await pumpAd(tester, listing: wholeAd());
      ListingPicture.picture = (_) => MemoryImage(Uint8List(3));
      await tap(tester, said('Remove photo 1'));
      adOf(tester).openStep(2);
      await settleAd(tester);
      adOf(tester).openStep(1);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await settleAd(tester);
      expect(tester.takeException(), isNull);
      expect(
        find.byWidgetPredicate(
          (w) => w is AppIcon && w.glyph == AppGlyph.camera,
        ),
        findsNWidgets(2),
      );
      await tap(tester, said('Remove photo 1'));
      expect(adOf(tester).photos, isEmpty);
    });
  });

  group('the title', () {
    testWidgets('fills itself from the model and the size', (tester) async {
      await pumpAd(tester);
      await firstStep(tester);
      expect(written(tester, 'Ad title *'), 'Apple iPhone 13, 6 / 128 GB');
      // A second tap takes the size off.
      await tap(tester, said('6 / 128 GB'));
      expect(written(tester, 'Ad title *'), 'Apple iPhone 13');
    });

    testWidgets('one that was written stays', (tester) async {
      await pumpAd(tester);
      await write(tester, 'Ad title *', 'Very good phone');
      await firstStep(tester);
      expect(written(tester, 'Ad title *'), 'Very good phone');
    });

    testWidgets('has no more than 80 letters, on one line', (tester) async {
      await pumpAd(tester);
      await write(tester, 'Ad title *', 'a\nb${'c' * 90}');
      expect(written(tester, 'Ad title *'), 'ab${'c' * 78}');
    });
  });

  group('another size', () {
    testWidgets('is typed, and sent', (tester) async {
      await pumpAd(tester, ads: ads);
      await firstStep(tester);
      await tap(tester, said('Other size'));
      expect(said('6 / 128 GB'), findsNothing);
      expect(written(tester, 'RAM / storage'), '6 / 128 GB');
      await write(tester, 'RAM / storage', '16 / 1 TB');
      expect(written(tester, 'Ad title *'), 'Apple iPhone 13, 16 / 1 TB');

      // Back to the list it is not sent, for it cannot be seen there.
      await tap(tester, said('Choose from the list'));
      expect(said('6 / 128 GB'), findsOneWidget);
      expect(written(tester, 'Ad title *'), 'Apple iPhone 13');
      await tap(tester, said('Other size'));
      expect(written(tester, 'RAM / storage'), '16 / 1 TB');
    });

    testWidgets('of an ad that is changed has its field open', (tester) async {
      await pumpAd(
        tester,
        ads: ads,
        listing: wholeAd({'storage': '16 / 512 GB'}),
      );
      expect(said('Choose from the list'), findsOneWidget);
      expect(written(tester, 'RAM / storage'), '16 / 512 GB');
      await save(tester);
      expect(ads.sent.single.$2, {...changed, 'storage': '16 / 512 GB'});
    });
  });

  testWidgets('the age is taken off with a second tap, and the bill and the '
      'box are two questions', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpAd(tester, listing: wholeAd());
    await next(tester);
    await tap(tester, said('1–2 years'));
    expect(adOf(tester).age, '1–2 years');
    await tap(tester, said('1–2 years'));
    expect(adOf(tester).age, isNull);
    await tap(tester, said('Box and accessories included'));
    expect((adOf(tester).bill, adOf(tester).box), (true, true));
    final flags = tester
        .getSemantics(said('Box and accessories included'))
        .getSemanticsData()
        .flagsCollection;
    expect(flags.isChecked, CheckedState.isTrue);
    handle.dispose();
  });

  group('the price', () {
    testWidgets('is written with commas, and holds seven digits', (
      tester,
    ) async {
      await pumpAd(tester);
      adOf(tester).openStep(3);
      await settleAd(tester);
      await write(tester, 'Price', 'Rs 99999');
      expect(written(tester, 'Price'), '99,999');
      await write(tester, 'Price', '12345678');
      expect(written(tester, 'Price'), '99,999');
    });

    testWidgets('a comma that is deleted takes its digit with it', (
      tester,
    ) async {
      await pumpAd(tester);
      adOf(tester).openStep(3);
      await settleAd(tester);
      await write(tester, 'Price', '28000');
      final typed = tester.widget<TextField>(field('Price')).controller!
        ..selection = const TextSelection.collapsed(offset: 3);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '28000',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      await settleAd(tester);
      expect(typed.text, '2,000');
      expect(typed.selection.baseOffset, 2);
    });
  });

  group('leaving', () {
    testWidgets('does not ask when nothing was filled in', (tester) async {
      final answer = await pumpAd(tester);
      await back(tester);
      expect(answer.closed, isTrue);
      expect(answer.saved, isFalse);
    });

    testWidgets('nor when an ad was only looked at', (tester) async {
      final answer = await pumpAd(tester, listing: wholeAd());
      await next(tester);
      await back(tester);
      await back(tester);
      expect(answer.closed, isTrue);
    });

    testWidgets('asks when something was, and stays', (tester) async {
      final answer = await pumpAd(tester, ads: ads);
      await fill(tester);
      await back(tester);
      await back(tester);
      await back(tester);
      expect(find.text('Leave without posting?'), findsOneWidget);
      expect(find.text('Your photos and words will be lost.'), findsOneWidget);
      await tester.tap(find.text('Stay'));
      await settleAd(tester);
      expect(answer.closed, isFalse);
      await next(tester);
      await next(tester);
      await post(tester);
      expect(ads.sent.single.$2, whole);
    });

    testWidgets('asks for one typed word, also with the Back button', (
      tester,
    ) async {
      final answer = await pumpAd(tester);
      await write(tester, 'Ad title *', 'x');
      await tap(tester, said('Back'));
      await tester.tap(find.text('Leave'));
      await settleAd(tester);
      expect(answer.closed, isTrue);
      expect(answer.saved, isFalse);
    });

    testWidgets('not for a word that was taken out again', (tester) async {
      final answer = await pumpAd(tester);
      await write(tester, 'Ad title *', 'x');
      await write(tester, 'Ad title *', '');
      await back(tester);
      expect(answer.closed, isTrue);
    });

    testWidgets('has its own words for an ad that is changed', (tester) async {
      await pumpAd(tester, listing: wholeAd());
      await next(tester);
      await tap(tester, said('Good, Light signs of use. Everything works.'));
      await back(tester);
      await back(tester);
      expect(find.text('Leave without saving?'), findsOneWidget);
      expect(find.text('Your changes will be lost.'), findsOneWidget);
    });

    testWidgets('while it is being sent Back does nothing', (tester) async {
      ads.hold = Completer();
      final answer = await pumpAd(tester, ads: ads);
      await fill(tester);
      await post(tester);
      expect(find.text('Posting…'), findsOneWidget);
      await back(tester);
      await tester.tap(said('Back'));
      await tester.tap(said('Posting…'), warnIfMissed: false);
      await settleAd(tester);
      expect(onStep(3), isTrue);
      expect(answer.closed, isFalse);
      expect(ads.sent, hasLength(1));
      ads.hold!.complete();
      await settleAd(tester);
      expect(find.byType(AnimatedSuccessView), findsOneWidget);
    });

    testWidgets('while an ad is saved from its first step nothing moves', (
      tester,
    ) async {
      ads.hold = Completer();
      final answer = await pumpAd(tester, ads: ads, listing: wholeAd());
      await save(tester);
      expect(find.text('Saving…'), findsOneWidget);
      await tester.tap(said('Continue'), warnIfMissed: false);
      await tester.tap(
        said('Apple iPhone 13, Tap to change'),
        warnIfMissed: false,
      );
      await back(tester);
      expect(onStep(1), isTrue);
      expect(find.text('Which phone are you selling?'), findsNothing);
      ads.hold!.complete();
      await settleAd(tester);
      expect(answer.saved, isTrue);
    });
  });

  group('choose model', () {
    late FakeModels models;
    setUp(() => models = FakeModels());

    Future<void> open(WidgetTester tester) async {
      await pumpAd(tester, models: models);
      await tap(
        tester,
        said('Choose model (optional), Helps buyers find your ad'),
      );
    }

    Future<void> search(WidgetTester tester, String words) async {
      await tester.enterText(find.byType(TextField).last, words);
      await tester.pump();
    }

    testWidgets('asks once, a moment after the last letter', (tester) async {
      await open(tester);
      expect(models.asked, ['']);
      for (final words in ['g', 'ga', 'gal']) {
        await search(tester, words);
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(models.asked, ['']);
      await tester.pump(const Duration(milliseconds: 100));
      expect(models.asked, ['', 'gal']);
    });

    testWidgets('an old answer that comes late is not used', (tester) async {
      await open(tester);
      final old = models.hold['gal'] = Completer();
      final last = models.hold['iph'] = Completer();
      await search(tester, 'gal');
      await tester.pump(const Duration(milliseconds: 300));
      await search(tester, 'iph');
      await tester.pump(const Duration(milliseconds: 300));
      last.complete([
        {'id': 1, 'display_name': 'iPhone', 'image': null},
      ]);
      await settleAd(tester);
      old.complete([
        {'id': 2, 'display_name': 'Galaxy', 'image': null},
      ]);
      await settleAd(tester);
      expect(said('iPhone'), findsOneWidget);
      expect(said('Galaxy'), findsNothing);
    });

    testWidgets('nor one that comes while the next letters are typed', (
      tester,
    ) async {
      await open(tester);
      final old = models.hold['gal'] = Completer();
      await search(tester, 'gal');
      await tester.pump(const Duration(milliseconds: 300));
      await search(tester, 'iph');
      old.completeError(ApiException('No connection', code: 'network'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('No connection'), findsNothing);
      await settleAd(tester);
      expect(said('Apple iPhone 13'), findsOneWidget);
    });

    testWidgets('says that it failed, and asks again', (tester) async {
      models.error = ApiException('Offline', code: 'network');
      await open(tester);
      expect(find.text('No connection'), findsOneWidget);
      expect(
        said('My model isn’t listed, Just describe it in the title'),
        findsNothing,
      );
      models.error = null;
      await tester.tap(find.text('Try again'));
      await settleAd(tester);
      expect(said('Apple iPhone 16'), findsOneWidget);

      models.error = Exception('broken');
      await search(tester, 'x');
      await tester.pump(const Duration(milliseconds: 300));
      await settleAd(tester);
      expect(find.text('Something went wrong'), findsOneWidget);
    });

    testWidgets('a model that is not in the list', (tester) async {
      await pumpAd(tester, ads: ads, models: models, listing: wholeAd());
      await tap(tester, said('Apple iPhone 13, Tap to change'));
      await tap(
        tester,
        said('My model isn’t listed, Just describe it in the title'),
      );
      await save(tester);
      expect(ads.sent.single.$2, {...changed, 'model_id': null});
    });
  });

  testWidgets('a place without an area, and one without a name', (
    tester,
  ) async {
    await pumpAd(tester);
    final vm = adOf(tester)..openStep(3);
    vm.setPlace(kerala);
    await settleAd(tester);
    expect(said('Alappuzha, Kerala'), findsOneWidget);
    vm.setPlace(
      const MarketPlace(lat: 1, lng: 2, name: '', label: 'Kochi, Kerala'),
    );
    await settleAd(tester);
    expect(said('Kochi, Kerala'), findsOneWidget);
    vm.setPlace(const MarketPlace(lat: 1, lng: 2, name: 'Kochi'));
    await settleAd(tester);
    expect(said('Kochi'), findsOneWidget);
  });

  group('fits', () {
    final yellow = AppThemeColors.of(
      main: const Color(0xFFF7E9A0),
      accent: const Color(0xFFF2C94C),
      page: const Color(0xFFFFFFFF),
      text: const Color(0xFF111C36),
    )!;
    for (final (name, size, text, theme) in [
      ('a small phone', const Size(360, 640), 1.0, null),
      ('a large phone', const Size(480, 1040), 1.0, null),
      ('a phone on its side', const Size(915, 412), 1.0, null),
      ('a small phone with large text', const Size(360, 640), 2.0, null),
      ('a pale yellow theme', const Size(412, 915), 1.0, yellow),
    ]) {
      testWidgets(name, (tester) async {
        await pumpAd(tester, size: size, text: text, theme: theme);
        final vm = adOf(tester);
        await next(tester);
        expectNoOverflow(tester);
        vm
          ..addPhotos([newPhoto(), newPhoto()])
          ..setModel({
            'id': 9,
            'display_name': 'Samsung Galaxy Z Fold 6 Special Edition Titanium',
          })
          ..selectStorage('12 / 512 GB')
          ..toggleOtherSize()
          ..setBill(true)
          ..setPlace(
            const MarketPlace(
              lat: 1,
              lng: 2,
              name: 'Thiruvananthapuram International Airport',
              label: 'Thiruvananthapuram, Kerala, India',
            ),
          );
        vm.priceController.text = '10,00,000';
        vm.descriptionController.text = 'Battery health is 88%. ' * 20;
        for (final step in [1, 2, 3]) {
          vm.openStep(step);
          await settleAd(tester);
          expectNoOverflow(tester);
          // The field that is typed in stays over the keyboard.
          final fields = find.byType(TextField);
          for (var i = 0; i < fields.evaluate().length; i++) {
            final it = fields.at(i);
            await tester.ensureVisible(it);
            await settleAd(tester);
            await tester.tap(it);
            final keys = size.height < 500 ? 180.0 : 290.0;
            tester.view.viewInsets = FakeViewPadding(bottom: keys);
            await settleAd(tester);
            expectNoOverflow(tester);
            final edit = tester
                .state<EditableTextState>(
                  find.descendant(of: it, matching: find.byType(EditableText)),
                )
                .renderEditable;
            final caret = edit
                .getLocalRectForCaret(edit.selection!.extent)
                .shift(edit.localToGlobal(Offset.zero));
            final page = tester.getRect(find.byKey(ValueKey(step)));
            expect(caret.top, greaterThanOrEqualTo(page.top));
            expect(caret.bottom, lessThanOrEqualTo(size.height - keys));
            tester.view.viewInsets = FakeViewPadding.zero;
            await settleAd(tester);
          }
        }
      });
    }
  });
}
