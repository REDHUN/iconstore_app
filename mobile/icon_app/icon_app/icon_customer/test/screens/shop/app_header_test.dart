import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/design/header_art.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/shell/widgets/service_bar.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/screens/shop/shop_view_model.dart';
import 'package:icon_customer/screens/shop/widgets/hero_backdrop.dart';
import 'package:icon_customer/state/store_header.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';
import 'package:lottie/lottie.dart';

import '../../support/components.dart';
import '../../support/home_layouts.dart';

/// The top of the app as Odoo chooses it. The colours in here are made up: none
/// of them is written in the app.

const _picture = 'https://example.test/header.webp';
const _film = 'https://example.test/header.json';

Map<String, dynamic> _header({
  String style = 'light',
  Object? top = '#86ACF0',
  Object? bottom = '#F0F5FD',
  Object? image,
  Object? animation,
  Object? end,
  Object? text,
  Object? selected,
  Object? icon,
  Object? highlight,
}) => {
  'id': 7,
  'style': style,
  'top_color': top,
  'bottom_color': bottom,
  'image': image,
  'animation': animation,
  'date_end': end,
  'text_color': ?text,
  'selected_text_color': ?selected,
  'icon_color': ?icon,
  'highlight_color': ?highlight,
};

/// The smallest animation there is: a square, for two seconds.
Uint8List _square() => utf8.encode(
  jsonEncode({
    'v': '5.7.0',
    'fr': 30,
    'ip': 0,
    'op': 60,
    'w': 412,
    'h': 262,
    'layers': [
      {
        'ty': 1,
        'nm': 'a',
        'ind': 1,
        'ip': 0,
        'op': 60,
        'st': 0,
        'sw': 40,
        'sh': 40,
        'sc': '#ff6600',
        'ks': {
          'o': {'a': 0, 'k': 100},
          'r': {'a': 0, 'k': 0},
          'p': {
            'a': 0,
            'k': [200, 60, 0],
          },
          'a': {
            'a': 0,
            'k': [0, 0, 0],
          },
          's': {
            'a': 0,
            'k': [100, 100, 100],
          },
        },
      },
    ],
  }),
);

/// Lets the reading that happens away from the main thread finish.
Future<void> _arrive(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

MastheadColors _colours(WidgetTester tester) =>
    tester.element(find.byType(MastheadSearch)).masthead;

SystemUiOverlayStyle _clock(WidgetTester tester) => tester
    .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
    )
    .value;

HeaderLook? _look(WidgetTester tester) =>
    tester.widget<HeroBackdrop>(find.byType(HeroBackdrop)).look;

class _Server implements ShopRepository {
  int layoutVersion = 4;
  String revision = '7-a';
  Object? header;
  bool down = false;
  bool published = true;
  int loads = 0;
  int asked = 0;
  int ttl = 300;
  HomeLayoutResponse? kept;

  @override
  Future<HomeLayoutResponse?> getCachedDynamicHome() async => kept;

  @override
  Future<HomeLayoutResponse> fetchDynamicHome({
    String? platform,
    String? appVersion,
    String layoutKey = 'store_home',
  }) async {
    if (down) throw Exception('no internet');
    loads++;
    final layout = HomeLayoutResponse.fromJson({
      'layout_key': layoutKey,
      'layout_version': layoutVersion,
      'header_revision': revision,
      'header': header,
      'cache_ttl': ttl,
      'sections': [if (published) heroSection()],
    }, fetchedAtUtc: DateTime.now().toUtc());
    if (!published) throw EmptyHomeLayout(layout);
    return layout;
  }

  @override
  Future<Map<String, dynamic>> fetchHomeVersion({
    String? platform,
    String layoutKey = 'store_home',
  }) async {
    if (down) throw Exception('no internet');
    asked++;
    return {'layout_version': layoutVersion, 'header_revision': revision};
  }

  @override
  Future<Map<String, dynamic>> fetchHome({
    List<String> phoneTypes = const [],
  }) async => {};

  @override
  Future<Map<String, dynamic>> fetchProducts({
    int page = 1,
    String? query,
    String? phoneType,
    List<String> phoneTypes = const [],
    int? brandId,
    int? categoryId,
    int? collectionId,
    double? minPrice,
    double? maxPrice,
    String sort = 'featured',
  }) async => {};

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

ShopViewModel _model(_Server server) {
  setupDependencies();
  sl<StoreHeader>().value = null;
  final vm = ShopViewModel(repository: server);
  addTearDown(vm.dispose);
  return vm;
}

String _utc(Duration fromNow) => DateTime.now()
    .toUtc()
    .add(fromNow)
    .toIso8601String()
    .substring(0, 19)
    .replaceFirst('T', ' ');

void main() {
  setUpAll(loadAppFonts);
  tearDown(HeaderArt.reset);

  group('what the server sent', () {
    test('no header, and one that is not a header, are both none', () {
      for (final bad in [null, 'winter', 7, <String, dynamic>{}, <dynamic>[]]) {
        final layout = HomeLayoutResponse.fromJson({
          'header': bad,
          'sections': [bannerSection()],
        });
        expect(layout.header, isNull, reason: '$bad');
        expect(layout.headerRevision, '');
        expect(layout.sections, hasLength(1));
      }
    });

    test('one bad value loses that value and nothing else', () {
      final header = AppHeaderModel.tryParse({
        'id': 7,
        'style': 'light',
        'top_color': 'blue',
        'bottom_color': '#F0F5FD',
        'text_color': 'gold',
        'icon_color': 7,
        'highlight_color': '#B8860B',
        'image': 'not an address',
        'animation': 12,
        'date_end': 'soon',
      })!;
      expect(header.imageUrl, isNull);
      expect(header.animationUrl, isNull);
      expect(header.dateEnd, isNull);
      final look = headerLookOf(header, AppPalette.midnightNavyTangerineLight)!;
      expect(look.light, isTrue);
      expect(look.bottom, AppPalette.fromHex('#F0F5FD', AppPalette.night));
      expect(look.top.a, 1);
      expect((look.text, look.icon), (null, null));
      expect(look.highlight, AppPalette.tryHex('#B8860B'));
    });

    test('the copy on the phone keeps the header', () {
      final layout = HomeLayoutResponse.fromJson({
        'header': _header(
          image: _picture,
          end: '2030-01-02 03:04:05',
          text: '#7A1020',
          selected: '#C2410C',
          icon: '#5A0E18',
          highlight: '#B8860B',
        ),
        'header_revision': '7-a',
        'sections': [bannerSection()],
      });
      final kept = HomeLayoutResponse.tryDecode(layout.encode())!;
      expect(kept.headerRevision, '7-a');
      expect(kept.header!.imageUrl, _picture);
      expect(kept.header!.topColor, '#86ACF0');
      expect(kept.header!.textColor, '#7A1020');
      expect(kept.header!.selectedTextColor, '#C2410C');
      expect(kept.header!.iconColor, '#5A0E18');
      expect(kept.header!.highlightColor, '#B8860B');
      expect(kept.header!.dateEnd, DateTime.utc(2030, 1, 2, 3, 4, 5));
    });
  });

  group('keeping it fresh', () {
    test('one switched on in Odoo shows by itself, a little later', () async {
      final server = _Server()..ttl = 1;
      final vm = _model(server);
      await vm.load(forceRefresh: true);
      expect(vm.header, isNull);
      final entrance = vm.entranceKey;
      server
        ..header = _header()
        ..revision = '7-b';
      // The server says how often to ask: every second here, five minutes in
      // the shop.
      await Future<void>.delayed(const Duration(milliseconds: 1600));
      expect(vm.header!.id, 7);
      expect(sl<StoreHeader>().value, same(vm.header));
      expect(vm.entranceKey, entrance, reason: 'the page did not change');
    });

    test('nothing is asked with the app in the background', () async {
      final server = _Server()..ttl = 1;
      final vm = _model(server);
      await vm.load(forceRefresh: true);
      vm.restHeader();
      await Future<void>.delayed(const Duration(milliseconds: 1600));
      expect(server.asked, 0);
    });

    test('the version answer alone is enough to load it again', () async {
      final server = _Server()..ttl = 0;
      final vm = _model(server);
      await vm.load(forceRefresh: true);
      await vm.refreshIfNeeded();
      expect(server.loads, 1, reason: 'nothing is new');
      server
        ..revision = '7-b'
        ..header = _header();
      await vm.refreshIfNeeded();
      expect(server.loads, 2);
      expect(vm.header, isNotNull);
    });

    test('a kept header that is over is not worn, without internet', () async {
      HomeLayoutResponse kept(String end) => HomeLayoutResponse.fromJson({
        'header': _header(end: end),
        'sections': [heroSection()],
      });
      for (final (end, worn) in [
        (_utc(const Duration(minutes: -1)), false),
        (_utc(const Duration(days: 1)), true),
      ]) {
        final server = _Server()
          ..down = true
          ..kept = kept(end);
        final vm = _model(server);
        await vm.load();
        expect(vm.hasDynamicLayout, isTrue);
        expect(vm.header != null, worn, reason: end);
      }
    });

    test('the end is read by the clock of the server', () async {
      // The phone is a day behind. By the shop's clock the header is over.
      final fetched = DateTime.now().toUtc();
      final server = _Server()
        ..down = true
        ..kept = HomeLayoutResponse.fromJson({
          'header': _header(end: _utc(const Duration(hours: 1))),
          'server_time': _utc(const Duration(days: 1)),
          'sections': [heroSection()],
        }, fetchedAtUtc: fetched);
      final vm = _model(server);
      await vm.load();
      expect(vm.header, isNull);
    });

    test('it goes by itself when it ends', () async {
      final server = _Server()
        ..header = _header(end: _utc(const Duration(seconds: 2)));
      final vm = _model(server);
      await vm.load(forceRefresh: true);
      expect(vm.header, isNotNull);
      server.down = true;
      await Future<void>.delayed(const Duration(milliseconds: 3800));
      expect(vm.header, isNull);
      expect(sl<StoreHeader>().value, isNull);
    });

    test('a page that was never published wears its header too', () async {
      final server = _Server()
        ..published = false
        ..header = _header();
      final vm = _model(server);
      await vm.load(forceRefresh: true);
      expect(vm.hasDynamicLayout, isFalse);
      expect(vm.header, isNotNull);
    });

    test(
      'an app that opens on Marketplace has the one from last time',
      () async {
        final server = _Server()
          ..kept = HomeLayoutResponse.fromJson({
            'header': _header(),
            'sections': [heroSection()],
          });
        final header = StoreHeader();
        await header.restore(server);
        expect(header.value, isNotNull);
        final told = StoreHeader()..value = null;
        await told.restore(server);
        expect(told.value, isNull, reason: 'what the Store says goes first');
      },
    );
  });

  testWidgets('without a header everything is the app\'s own navy', (
    tester,
  ) async {
    await pumpHome(tester, [heroSection()], header: {'id': 'x'});
    final navy = AppPalette.midnightNavyTangerineLight.onInverseGround(
      AppPalette.midnightNavyTangerineLight.surfaceInverse,
    );
    final colours = _colours(tester);
    expect(colours.tab, navy.textPrimary);
    expect(colours.tabRest, navy.textSecondary);
    expect(colours.field, AppMasthead.field(navy));
    expect(_clock(tester).statusBarIconBrightness, Brightness.light);
    expect(find.byType(HeaderAnimation), findsNothing);
    expect(find.byType(Lottie), findsWidgets, reason: 'the bell and the bag');
    await _end(tester);
  });

  testWidgets('a light header has dark words and a dark clock', (tester) async {
    await pumpHome(tester, [heroSection()], header: _header(), bagCount: 2);
    final light = MastheadColors.light(
      AppPalette.fromHex('#F0F5FD', AppPalette.night),
    );
    final colours = _colours(tester);
    expect(colours.tab, light.tab);
    expect(colours.ground, light.ground);
    expect(_clock(tester).statusBarIconBrightness, Brightness.dark);
    for (final name in ['Store', 'Marketplace', 'Repair']) {
      final style = tester.widget<Text>(find.text(name)).style!;
      expect(style.color, AppPalette.headerInk, reason: name);
    }
    // Everything that was in the header still is.
    for (final label in [
      'Notifications',
      'Bag, 2 items',
      'Search by voice',
      'Filters',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    await _end(tester);
  });

  testWidgets('a dark header keeps the white words and the dark panel', (
    tester,
  ) async {
    await pumpHome(tester, [
      heroSection(),
    ], header: _header(style: 'dark', top: '#070C1C', bottom: '#16284C'));
    expect(_look(tester)!.light, isFalse);
    expect(
      tester.widget<FolderTabs>(find.byType(FolderTabs)).panel,
      AppMasthead.panel(AppPalette.midnightNavyTangerineLight),
    );
    expect(_clock(tester).statusBarIconBrightness, Brightness.light);
    await _end(tester);
  });

  group('words and icons in the shop\'s own colours', () {
    final text = AppPalette.tryHex('#7A1020')!;
    final icon = AppPalette.tryHex('#5A0E18')!;
    final gold = AppPalette.tryHex('#B8860B')!;
    Color of(WidgetTester tester, String word) =>
        tester.widget<Text>(find.text(word)).style!.color!;

    testWidgets('are worn on a light header', (tester) async {
      await pumpHome(
        tester,
        [heroSection()],
        header: _header(text: '#7A1020', icon: '#5A0E18', highlight: '#B8860B'),
      );
      await tester.pump(const Duration(seconds: 1)); // the fade to them
      for (final name in ['Store', 'Marketplace', 'Repair']) {
        expect(of(tester, name), text, reason: name);
      }
      expect(
        DefaultTextStyle.of(tester.element(find.text('Brand New'))).style.color,
        text,
      );
      expect(of(tester, 'STORE'), icon);
      final own = MastheadColors.light(
        AppPalette.fromHex('#F0F5FD', AppPalette.night),
      );
      final colours = _colours(tester);
      expect((colours.mark, colours.tabIconRest), (icon, icon));
      expect((colours.tabIcon, colours.line), (gold, gold));
      expect(colours.fieldText, own.fieldText);
      expect(colours.dash, own.dash, reason: 'on the hero, not the header');
      await _end(tester);
    });

    testWidgets('are worn on a dark one, not on the white page', (
      tester,
    ) async {
      await pumpHome(tester, [heroSection()], header: _header(style: 'dark'));
      final own = _colours(tester);
      await _end(tester);
      await pumpHome(
        tester,
        [heroSection()],
        header: _header(
          style: 'dark',
          text: '#7A1020',
          icon: '#5A0E18',
          highlight: '#B8860B',
        ),
      );
      final colours = _colours(tester);
      expect(colours.tab, text);
      expect(colours.tabRest, text.withValues(alpha: AppMasthead.restStrength));
      expect(colours.mark, icon);
      expect(colours.pageTab, own.pageTab);
      expect(colours.pageTabIcon, own.pageTabIcon);
      await _end(tester);
    });

    testWidgets('the selected name can have one of its own', (tester) async {
      final red = AppPalette.tryHex('#C2410C')!;
      for (final (names, others) in [
        (null, AppPalette.headerInk),
        ('#7A1020', text),
      ]) {
        await pumpHome(tester, [
          heroSection(),
        ], header: _header(text: names, selected: '#C2410C'));
        await tester.pump(const Duration(seconds: 1)); // the fade to them
        expect(of(tester, 'Store'), red);
        expect(of(tester, 'Marketplace'), others);
        final colours = _colours(tester);
        expect((colours.choice, colours.pageTab), (red, red));
        expect(colours.choiceRest, isNot(red));
        await _end(tester);
      }
    });

    testWidgets('one chosen alone leaves the others to the app', (
      tester,
    ) async {
      await pumpHome(tester, [heroSection()], header: _header(icon: '#5A0E18'));
      final colours = _colours(tester);
      expect(colours.mark, icon);
      expect(colours.tab, AppPalette.headerInk);
      expect(colours.tabIcon, AppPalette.headerOpen);
      await _end(tester);
    });
  });

  testWidgets('nothing changes size or place under a header', (tester) async {
    List<Rect> places() => [
      for (final f in [
        find.text('Store'),
        find.text('Repair'),
        find.text('Brand New'),
        find.byType(MastheadSearch),
        find.text('Look closer'),
      ])
        tester.getRect(f),
    ];
    await pumpHome(tester, [heroSection()]);
    final before = places();
    await _end(tester);
    await pumpHome(tester, [heroSection()], header: _header());
    expect(places(), before);
    await _end(tester);
  });

  testWidgets('scrolled, the rows that stay are on the bottom colour', (
    tester,
  ) async {
    await pumpHome(tester, [
      heroSection(),
      for (var i = 0; i < 80; i++)
        {'id': 9, 'type': 'spacer_divider', 'config': <String, dynamic>{}},
    ], header: _header());
    tester
        .state<ScrollableState>(
          find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        )
        .position
        .jumpTo(300);
    await tester.pump();
    await tester.pump();
    final block =
        tester
                .widget<DecoratedBox>(
                  find
                      .descendant(
                        of: find.byType(SliverPersistentHeader),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;
    expect(block.color, AppPalette.fromHex('#F0F5FD', AppPalette.night));
    expect((block.border! as Border).bottom.color.a, greaterThan(0));
    expect(find.text('Marketplace'), findsNothing);
    expect(find.byType(HeaderAnimation), findsNothing);
    await _end(tester);
  });

  testWidgets('each tab wears its own, and the old one stays until then', (
    tester,
  ) async {
    await pumpHome(
      tester,
      [heroSection()],
      header: _header(),
      renewedHeader: _header(top: '#111111', bottom: '#222222', style: 'dark'),
    );
    await tester.tap(find.text('iCON Renewed'));
    await tester.pump();
    final before = _colours(tester).tab;
    await tester.pump(const Duration(milliseconds: 150));
    final between = _colours(tester).tab;
    await tester.pump(const Duration(milliseconds: 600));
    final after = _colours(tester).tab;
    expect(_look(tester)!.light, isFalse);
    expect(before, AppPalette.headerInk);
    expect(after, AppPalette.white);
    // On the way, and not there yet: a fade and not a jump.
    expect(between, isNot(before));
    expect(between, isNot(after));
    await _end(tester);
  });

  group('the picture', () {
    testWidgets('one that does not arrive leaves the two colours', (
      tester,
    ) async {
      HeaderArt.picture = (_) => MemoryImage(Uint8List(4));
      await pumpHome(tester, [heroSection()], header: _header(image: _picture));
      await _arrive(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(HeaderPicture), findsOneWidget);
      expect(_look(tester)!.top.a, 1);
      await _end(tester);
    });

    for (final (bar, width) in [(0.0, 360.0), (40.0, 412.0), (59.0, 412.0)]) {
      testWidgets('44 in the drawing is at the tabs, $width wide under $bar', (
        tester,
      ) async {
        await pumpHome(
          tester,
          [heroSection()],
          header: _header(image: _picture, animation: _film),
          width: width,
          statusBar: bar,
        );
        final tabs = tester.getTopLeft(find.byType(FolderTabs)).dy;
        final picture = tester.widget<HeaderPicture>(
          find.byType(HeaderPicture),
        );
        expect(tester.getTopLeft(find.byType(HeaderPicture)).dy, 0);
        expect(picture.tabsTop, tabs);
        expect(tester.getTopLeft(find.byType(HeaderAnimation)).dy, tabs);
        expectNoOverflow(tester);
        await _end(tester);
      });
    }
  });

  group('the animation', () {
    Finder drawn() => find.descendant(
      of: find.byType(HeaderAnimation),
      matching: find.byType(Lottie),
    );

    Future<void> open(
      WidgetTester tester, {
      double textScale = 1,
      bool reducedMotion = false,
    }) async {
      await pumpHome(
        tester,
        [heroSection()],
        header: _header(animation: _film),
        textScale: textScale,
        reducedMotion: reducedMotion,
      );
      await _arrive(tester);
      expect(tester.takeException(), isNull);
    }

    testWidgets('is over the panel, under the words, and ends at the search', (
      tester,
    ) async {
      HeaderArt.file = (_) async => _square();
      await open(tester);
      expect(drawn(), findsOneWidget);
      expect(tester.widget<Lottie>(drawn()).animate, isTrue);

      final folder = tester.widget<Stack>(
        find
            .descendant(
              of: find.byType(FolderTabs),
              matching: find.byType(Stack),
            )
            .first,
      );
      int layer(bool Function(Widget) test) => folder.children.indexWhere(
        (c) => c is Positioned ? test(c.child) : test(c),
      );
      final panel = layer((w) => w is FolderShape);
      final film = layer((w) => w is HeaderAnimation);
      final words = layer((w) => w is Container);
      expect([panel, film, words], [0, 1, 2]);

      final clip = tester.widget<ClipRect>(
        find
            .descendant(
              of: find.byType(HeaderAnimation),
              matching: find.byType(ClipRect),
            )
            .first,
      );
      final box = tester.getRect(find.byType(HeaderAnimation));
      final search = tester.getRect(find.byType(MastheadSearch));
      expect(
        box.top + clip.clipper!.getClip(box.size).bottom,
        moreOrLessEquals(search.bottom),
      );
      // Taps go through it.
      await tester.tap(find.bySemanticsLabel('Notifications'));
      await _end(tester);
    });

    testWidgets('rests on its first frame with reduced motion', (tester) async {
      HeaderArt.file = (_) async => _square();
      await open(tester, reducedMotion: true);
      expect(tester.widget<Lottie>(drawn()).animate, isFalse);
      await _end(tester);
    });

    testWidgets('is left out with large text', (tester) async {
      HeaderArt.file = (_) async => _square();
      await open(tester, textScale: 1.6);
      expect(drawn(), findsNothing);
      await _end(tester);
    });

    for (final (what, file) in <(String, Future<Uint8List> Function(String))>[
      ('cannot be read', (_) async => utf8.encode('not an animation')),
      ('is over 300 KB', (_) async => Uint8List(HeaderArt.animationLimit + 1)),
      ('does not arrive', (_) async => throw Exception('no internet')),
    ]) {
      testWidgets('one that $what is left out in silence', (tester) async {
        HeaderArt.file = file;
        await open(tester);
        expect(drawn(), findsNothing);
        expect(find.text('Marketplace'), findsOneWidget);
        await _end(tester);
      });
    }
  });

  testWidgets('Marketplace wears the Store\'s header, without the animation', (
    tester,
  ) async {
    setupDependencies();
    sl<StoreHeader>().value = AppHeaderModel.tryParse(
      _header(animation: _film),
    );
    addTearDown(() => sl<StoreHeader>().value = null);
    await pumpComponent(
      tester,
      ServiceBar(index: 1, onSelect: (_) {}),
      width: 412,
      padding: EdgeInsets.zero,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.widget<Text>(find.text('Store')).style!.color,
      AppPalette.headerInk,
    );
    expect(find.byType(HeaderAnimation), findsNothing);
    expect(_clock(tester).statusBarIconBrightness, Brightness.dark);

    // Switched off, it fades back to the app's own.
    sl<StoreHeader>().value = null;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.widget<Text>(find.text('Store')).style!.color,
      isNot(AppPalette.headerInk),
    );
    expect(_clock(tester).statusBarIconBrightness, Brightness.light);
    await _end(tester);
  });

  test('every word on a light header can be read', () {
    double contrast(Color a, Color b) {
      final (x, y) = (a.computeLuminance() + 0.05, b.computeLuminance() + 0.05);
      return x > y ? x / y : y / x;
    }

    final light = MastheadColors.light(AppPalette.headerVeilTop);
    final colors = AppPalette.midnightNavyTangerineLight.onLightHeader();
    for (final ink in [
      light.choice,
      light.choiceRest,
      light.fieldText,
      colors.textSecondary,
    ]) {
      expect(contrast(ink, AppPalette.headerVeilFoot), greaterThan(4.5));
    }
    expect(contrast(colors.accent, colors.onAccent), greaterThan(4.5));
    expect(contrast(light.tabIcon, AppPalette.white), greaterThan(3));
  });
}
