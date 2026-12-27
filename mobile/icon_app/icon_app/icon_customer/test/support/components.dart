import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/theme/theme.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The harness every component test and golden runs through.
///
/// It exists so the goldens are comparable: one surface size, one palette, one
/// set of real fonts. A golden taken at a different width or in Ahem is not a
/// picture of the design, it is a picture of the test.
/// ─────────────────────────────────────────────────────────────────────────────

/// The design width. Everything is drawn at 390 and checked at 360.
const double designWidth = 390;

/// The narrow check. Nothing may overflow here.
const double narrowWidth = 360;

var _fontsLoaded = false;

/// Loads the bundled Inter and Instrument Sans faces into the test binding.
///
/// Without this, flutter_test draws everything in Ahem — black boxes — and a
/// golden tells you nothing about whether a name fits on two lines or a price
/// clears its neighbour. The faces are the same files the app ships, so the
/// metrics in a golden are the metrics on a device.
///
/// Each family gets its own files and nothing else. Instrument Sans has no ₹
/// sign, so a price that wandered into the heading face shows up here the same
/// way it would on a phone.
///
/// **Call it from `setUpAll`, never from inside a `testWidgets` body.** A test
/// body runs in a fake-async zone where real file I/O never completes, so
/// awaiting this there hangs the whole run with no output — which is exactly
/// what it did the first time.
Future<void> loadAppFonts() async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;
  TestWidgetsFlutterBinding.ensureInitialized();

  const faces = {
    AppTextStyles.textFamily: [
      'Inter-Regular',
      'Inter-Medium',
      'Inter-SemiBold',
      'Inter-Bold',
    ],
    AppTextStyles.displayFamily: [
      'InstrumentSans-Medium',
      'InstrumentSans-SemiBold',
    ],
  };
  for (final MapEntry(key: family, value: files) in faces.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(
        File('assets/fonts/$file.ttf').readAsBytes().then(
          (bytes) => ByteData.view(Uint8List.fromList(bytes).buffer),
        ),
      );
    }
    await loader.load();
  }

  // The glyphs. Without this every icon in a golden is an empty square, and
  // the condition line, the heart and the trust strip — all of which are an
  // icon plus three words — are half missing from the picture.
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

/// Pumps one component on a white page, inside the app's theme.
///
/// [width] and [textScale] are the two knobs the acceptance criteria name: the
/// design is 390 wide, has to survive 360, and has to survive 1.3x text. A
/// component is laid out in a column rather than centred so a tall one is not
/// silently clipped by the surface.
Future<void> pumpComponent(
  WidgetTester tester,
  Widget child, {
  double width = designWidth,
  double? height,
  AppColors palette = AppPalette.onyxSilverLight,
  double textScale = 1.0,

  /// True to pump as though the platform asked for reduced motion.
  bool reducedMotion = false,

  /// Padding around the component, so a golden shows its edges.
  EdgeInsetsGeometry padding = const EdgeInsets.all(AppSpacing.page),
}) async {
  assert(
    _fontsLoaded,
    'Call loadAppFonts() in setUpAll first, or everything draws in Ahem.',
  );

  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = Size(width, height ?? 800);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: Size(width, height ?? 800),
        textScaler: TextScaler.linear(textScale),
        disableAnimations: reducedMotion,
      ),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(palette),
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: padding,
              child: Align(alignment: Alignment.topCenter, child: child),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// Compares the whole surface against `test/ui/components/goldens/<name>.png`.
///
/// Call it after the component has settled. Regenerate with
/// `flutter test --update-goldens --tags golden`.
Future<void> expectComponentGolden(WidgetTester tester, String name) async {
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );
}

/// Fails if anything in the tree overflowed its box.
///
/// A RenderFlex overflow is a red-and-yellow stripe in debug and a silently
/// clipped price in release, which is the worse of the two. Every component
/// test runs this at 360 and at 1.3x text.
void expectNoOverflow(WidgetTester tester) {
  expect(
    tester.takeException(),
    isNull,
    reason: 'the component overflowed its constraints',
  );
}

/// ─────────────────────────────────────────────────────────────────────────────
/// Product photographs in a test.
///
/// flutter_test answers every network request with a 400, so an
/// [Image.network] in a golden would always draw "Image coming soon" and the
/// golden would be a picture of the empty state rather than of the card. These
/// overrides answer with a flat 8x8 square instead, so the photo panel in a
/// golden is a block of known colour at known size — which is all a golden
/// needs it to be.
///
/// Call [useTestImages] in `setUpAll`. A test that *wants* the empty state
/// passes no URL, rather than relying on the network failing.
/// ─────────────────────────────────────────────────────────────────────────────
final Uint8List _testPhoto = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAEUlEQVR42mPYsGELVsQwt'
  'CQA9sWFAfnRIKcAAAAASUVORK5CYII=',
);

void useTestImages() {
  final original = HttpOverrides.current;
  HttpOverrides.global = _PhotoHttpOverrides();
  addTearDown(() => HttpOverrides.global = original);
}

class _PhotoHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _PhotoClient();
}

class _PhotoClient implements HttpClient {
  @override
  bool autoUncompress = true;
  @override
  Duration? connectionTimeout;
  @override
  Duration idleTimeout = const Duration(seconds: 15);
  @override
  int? maxConnectionsPerHost;
  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _PhotoRequest(url);

  @override
  noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Only getUrl is served in tests.');
}

class _PhotoRequest implements HttpClientRequest {
  @override
  final Uri uri;
  _PhotoRequest(this.uri);

  @override
  final HttpHeaders headers = _PhotoHeaders();

  @override
  Future<HttpClientResponse> close() async => _PhotoResponse();

  @override
  noSuchMethod(Invocation invocation) => null;
}

class _PhotoResponse implements HttpClientResponse {
  @override
  int get statusCode => HttpStatus.ok;
  @override
  int get contentLength => _testPhoto.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  final HttpHeaders headers = _PhotoHeaders();

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.value(_testPhoto).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  noSuchMethod(Invocation invocation) => null;
}

class _PhotoHeaders implements HttpHeaders {
  @override
  noSuchMethod(Invocation invocation) => null;
}

/// Puts a picture in the image cache under [url], as though it had arrived.
///
/// The home page's pictures are kept on the phone's disk, which a test does not
/// have. [width] is how wide the picture is drawn, since that is what it is
/// decoded at and so part of its name in the cache.
Future<void> havePicture(
  WidgetTester tester,
  String url, {
  required double width,
}) async {
  await tester.runAsync(() async {
    final image = await decodeImageFromList(_testPhoto);
    final key = await ResizeImage(
      CachedNetworkImageProvider(url),
      width: width.round(),
    ).obtainKey(ImageConfiguration.empty);
    imageCache.putIfAbsent(
      key,
      () => OneFrameImageStreamCompleter(
        SynchronousFuture(ImageInfo(image: image)),
      ),
    );
  });
  addTearDown(imageCache.clear);
}

/// One product-card payload, shaped exactly as `ser_product_card` sends it.
///
/// Every field is overridable so a test can say what it is testing — a long
/// name, no image, no stock — without restating the other nine.
///
/// [price] is what the phone sells for and [newPrice] is its MRP, the same way
/// round as the server.
Map<String, dynamic> productPayload({
  int id = 1,
  String name = 'Apple iPhone 15 (Renewed)',
  String? image = 'https://example.test/iphone-15.png',
  num price = 62999,
  num newPrice = 79900,
  String phoneType = 'refurbished',
  String? phoneTypeLabel = 'iCON Renewed',
  int savingPct = 21,
  int warrantyMonths = 12,
  int variantCount = 1,
  bool inStock = true,
  List<Map<String, dynamic>> colors = const [],
}) => {
  'id': id,
  'name': name,
  'image': image,
  'price': price,
  'new_price': newPrice,
  'phone_type': phoneType,
  'phone_type_label': phoneTypeLabel,
  'saving_pct': savingPct,
  'warranty_months': warrantyMonths,
  'variant_count': variantCount,
  'variant_id': variantCount == 1 ? id : null,
  'in_stock': inStock,
  'qty_available': inStock ? 4 : 0,
  'colors': colors,
};

/// Three swatches as the catalogue sends them, one with no hex at all — which
/// the API does send, and which the swatch row has to draw rather than drop.
const sampleColours = <Map<String, dynamic>>[
  {'id': 11, 'name': 'Midnight', 'color': '#1C1C1E'},
  {'id': 12, 'name': 'Starlight', 'color': '#F5F0E8'},
  {'id': 13, 'name': 'Product Red', 'color': '#B3242B'},
  {'id': 14, 'name': 'Unlisted', 'color': null},
];
