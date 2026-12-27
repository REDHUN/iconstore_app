import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/listing_picture.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/market_repository.dart';
import 'package:icon_customer/screens/chat_thread/chat_thread_screen.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';

import 'market.dart' show marketPhoto;
import 'seller.dart';

/// A time as the server writes it.
String sentAgo(Duration ago) => DateTime.now()
    .toUtc()
    .subtract(ago)
    .toIso8601String()
    .replaceFirst('T', ' ')
    .split('.')
    .first;

Map<String, dynamic> said(
  int id,
  String body, {
  bool mine = false,
  Duration ago = Duration.zero,
}) => {
  'id': id,
  'body': body,
  'mine': mine,
  'sent_at': sentAgo(ago),
  'is_read': true,
};

/// A long chat, the newest message last.
List<Map<String, dynamic>> manyMessages(int count) => [
  for (var i = 1; i <= count; i++)
    said(
      i,
      'Message $i',
      mine: i.isOdd,
      ago: Duration(minutes: (count - i) * 2),
    ),
];

/// One chat in the shop, and what it was asked.
class FakeChat implements MarketRepository {
  String role = 'buyer';
  String otherName = 'Test Seller 1';
  bool closed = false;
  Map<String, dynamic> listing = {
    'id': 5,
    'title': 'iPhone 13, 128 GB, Midnight',
    'price': 28000,
    'image': 'http://shop.test/5',
    'state': 'active',
    'state_label': 'Active',
    'is_inspected': false,
  };
  List<Map<String, dynamic>> messages = [
    said(
      1,
      'Hi, is it still there?',
      mine: true,
      ago: const Duration(hours: 2),
    ),
    said(2, 'Yes, it is.', ago: const Duration(minutes: 5)),
  ];

  /// "open 5", "read 1" and what was sent.
  final asked = <String>[];
  final sent = <String>[];
  Object? fails;
  Object? sendFails;

  /// While one of these is set the server does not answer.
  Completer<void>? wait;
  Completer<void>? sendWait;

  Map<String, dynamic> get _thread => {
    'id': 1,
    'role': role,
    'other_name': otherName,
    'is_closed': closed,
    'listing': {...listing},
    'messages': [...messages],
  };

  Future<Map<String, dynamic>> _answer(String question) async {
    asked.add(question);
    await wait?.future;
    if (fails != null) throw fails!;
    return _thread;
  }

  @override
  bool get hasAuthToken => true;

  @override
  Future<Map<String, dynamic>> fetchThreads() async => {'items': const []};

  @override
  Future<Map<String, dynamic>> fetchThread(int threadId) =>
      _answer('read $threadId');

  @override
  Future<Map<String, dynamic>> openOrCreateThread(int listingId) =>
      _answer('open $listingId');

  @override
  Future<Map<String, dynamic>> sendMessage(int threadId, String body) async {
    sent.add(body);
    await sendWait?.future;
    if (sendFails != null) throw sendFails!;
    messages = [...messages, said(messages.length + 1, body, mine: true)];
    return _thread;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

/// The chat page by itself, with [shop] behind it.
Future<void> pumpChat(
  WidgetTester tester,
  FakeChat shop, {
  Size size = const Size(412, 915),
  double textScale = 1,
  double keyboard = 0,
  Widget page = const ChatThreadScreen(threadId: 1),
}) async {
  useFake<MarketRepository>(shop);
  setupDependencies();
  ListingPicture.picture = (_) => MemoryImage(marketPhoto);
  addTearDown(ListingPicture.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => MarketState(shop),
      child: MaterialApp(theme: buildAppTheme(), home: page),
    ),
  );
  await settleChat(tester);
}

Future<void> settleChat(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

/// The page asks the server again after 8 seconds.
Future<void> nextRefresh(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 8));
  await settleChat(tester);
}
