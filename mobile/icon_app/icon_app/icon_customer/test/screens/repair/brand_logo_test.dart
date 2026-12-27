import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/brand_logo.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:icon_customer/common/widgets/listing_picture.dart';
import 'package:icon_customer/theme/theme.dart';

/// A square file of 200 with a logo of [logo] in the middle, on white or on
/// nothing.
Future<Uint8List> _file(Size logo, {bool white = true}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const file = Rect.fromLTWH(0, 0, 200, 200);
  if (white) canvas.drawRect(file, Paint()..color = const Color(0xFFFFFFFF));
  canvas.drawRect(
    Rect.fromCenter(
      center: file.center,
      width: logo.width,
      height: logo.height,
    ),
    Paint()..color = const Color(0xFF102040),
  );
  final image = await recorder.endRecording().toImage(200, 200);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void main() {
  tearDown(() {
    BrandLogo.reset();
    ListingPicture.reset();
  });

  Future<LogoPart?> look(WidgetTester tester, Size logo, {bool white = true}) =>
      tester.runAsync<LogoPart?>(() async {
        final bytes = await _file(logo, white: white);
        ListingPicture.picture = (_) => MemoryImage(bytes);
        return BrandLogo.partOf('https://shop.test/logo.png');
      });

  testWidgets('a wide logo and a square one cover the same area', (
    tester,
  ) async {
    final wide = (await look(tester, const Size(150, 50)))!;
    BrandLogo.reset();
    final square = (await look(tester, const Size(100, 100), white: false))!;

    expect(wide.aspect, closeTo(3, 0.15));
    expect(square.aspect, closeTo(1, 0.05));
    final a = wide.sizeFor(980, const Size(60, 44));
    final b = square.sizeFor(980, const Size(60, 44));
    expect(a.width * a.height, closeTo(980, 1));
    expect(b.width * b.height, closeTo(980, 1));
  });

  testWidgets('a very wide logo is never wider than its room', (tester) async {
    final part = (await look(tester, const Size(190, 20)))!;
    final size = part.sizeFor(980, const Size(60, 44));
    expect(size.width, closeTo(60, 0.01));
    expect(size.aspectRatio, closeTo(part.aspect, 0.01));
  });

  Future<void> show(WidgetTester tester, Map<String, dynamic> brand) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Center(child: BrandLogo(brand)),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
  }

  testWidgets('a file that cannot be looked at is shown whole', (tester) async {
    ListingPicture.picture = (_) => MemoryImage(Uint8List.fromList([1, 2, 3]));
    await show(tester, {'name': 'Acme', 'logo': 'https://shop.test/x.png'});
    expect(find.byType(NetImage), findsOneWidget);
  });

  testWidgets('a brand without a logo shows its first letter', (tester) async {
    await show(tester, {'name': 'acme', 'logo': null});
    expect(find.text('A'), findsOneWidget);
  });
}
