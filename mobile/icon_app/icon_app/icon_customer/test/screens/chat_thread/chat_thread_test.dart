import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/marketplace_widgets.dart';
import 'package:icon_customer/screens/chat_thread/chat_thread_screen.dart';
import 'package:icon_customer/screens/chat_thread/widgets/chat_ad_card.dart';
import 'package:icon_customer/screens/chat_thread/widgets/chat_composer.dart';
import 'package:icon_customer/screens/chat_thread/widgets/chat_message_bubble.dart';
import 'package:icon_customer/screens/chat_thread/widgets/chat_quick_replies.dart';
import 'package:icon_customer/screens/chat_thread/widgets/chat_safety_note.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/ui/components/components.dart';
import 'package:provider/provider.dart';

import '../../support/chat.dart';
import '../../support/components.dart' show loadAppFonts;
import '../../support/login.dart' show FakeLogin, loginButton;

final _box = find.descendant(
  of: find.byType(ChatComposer),
  matching: find.byType(TextField),
);
final _offerField = find.descendant(
  of: find.byType(BottomSheet),
  matching: find.byType(TextField),
);
final _messages = find.byKey(const ValueKey('messages'));
final _offer = loginButton('Make an offer');
final _send = loginButton('Send');

/// The note is there with all of its words.
void _hasNote() => expect(
  find.text(
    'Keep the conversation here. Never send an advance payment, an OTP or '
    'your UPI PIN to anyone, however convincing the reason.',
  ),
  findsOneWidget,
);

bool _isOn(WidgetTester tester, Finder button) =>
    tester.widget<AppPressable>(button).onTap != null;

String _typed(WidgetTester tester) =>
    tester.widget<TextField>(_box).controller!.text;

ScrollPosition _place(WidgetTester tester) => tester
    .widget<ListView>(
      find.descendant(of: _messages, matching: find.byType(ListView)),
    )
    .controller!
    .position;

Future<void> _keyboard(WidgetTester tester, double height) async {
  tester.view.viewInsets = FakeViewPadding(bottom: height);
  await settleChat(tester);
}

void main() {
  setUpAll(loadAppFonts);

  group('who I am', () {
    testWidgets('the buyer sees the seller, the ad and the offers', (
      tester,
    ) async {
      await pumpChat(tester, FakeChat());

      expect(find.text('Test Seller 1'), findsOneWidget);
      expect(find.text('Seller'), findsOneWidget);
      expect(find.text('Buyer'), findsNothing);
      expect(find.text('T'), findsOneWidget);
      expect(find.text('₹28,000'), findsOneWidget);
      expect(find.bySemanticsLabel('iPhone 13, 128 GB, Midnight'), findsOne);
      expect(_offer, findsOneWidget);
      expect(find.byType(ChatQuickReplies), findsOneWidget);
      _hasNote();
    });

    testWidgets('the seller sees the buyer and makes no offers', (
      tester,
    ) async {
      await pumpChat(
        tester,
        FakeChat()
          ..role = 'seller'
          ..otherName = 'Test Buyer 1',
      );

      expect(find.text('Test Buyer 1'), findsOneWidget);
      expect(find.text('Buyer'), findsOneWidget);
      expect(find.text('Seller'), findsNothing);
      expect(_offer, findsNothing);
      expect(find.byType(ChatQuickReplies), findsNothing);
      expect(_box, findsOneWidget);
      _hasNote();
    });

    testWidgets('until the chat is there, only "Chat" and the warning', (
      tester,
    ) async {
      final shop = FakeChat()..wait = Completer();
      await pumpChat(tester, shop);
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text('Seller'), findsNothing);
      expect(_box, findsNothing);
      _hasNote();

      shop.wait!.complete();
      shop.wait = null;
      await settleChat(tester);
      expect(find.text('Chat'), findsNothing);
      expect(find.text('Test Seller 1'), findsOneWidget);
    });

    testWidgets('a chat that cannot be opened says why', (tester) async {
      await pumpChat(tester, FakeChat()..fails = 'The shop cannot be reached.');
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text('The shop cannot be reached.'), findsOneWidget);
      expect(_box, findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('the ad', () {
    testWidgets('a sold phone says so, where the button would be', (
      tester,
    ) async {
      final shop = FakeChat();
      shop.listing['state'] = 'sold';
      await pumpChat(tester, shop);

      expect(_offer, findsNothing);
      expect(find.byType(ChatQuickReplies), findsNothing);
      expect(find.text('Sold'), findsOneWidget);
      expect(
        tester.getCenter(find.text('Sold')).dx,
        greaterThan(tester.getTopRight(find.text('₹28,000')).dx),
      );
      expect(_box, findsOneWidget);
      _hasNote();
    });

    testWidgets('without a price there is nothing to offer', (tester) async {
      final shop = FakeChat();
      shop.listing['price'] = null;
      await pumpChat(tester, shop);

      expect(_offer, findsNothing);
      expect(find.byType(ChatQuickReplies), findsNothing);
      expect(find.textContaining('₹'), findsNothing);
      expect(find.textContaining('null'), findsNothing);
      expect(find.bySemanticsLabel('iPhone 13, 128 GB, Midnight'), findsOne);
    });

    testWidgets('an inspected phone keeps its badge beside the button', (
      tester,
    ) async {
      final shop = FakeChat();
      shop.listing['is_inspected'] = true;
      for (final width in const [360.0, 412.0, 480.0]) {
        await pumpChat(tester, shop, size: Size(width, 915));
        expect(find.byType(InspectedBadge), findsOneWidget);
        expect(_offer, findsOneWidget);
        expect(tester.takeException(), isNull, reason: '$width');
      }
    });

    testWidgets('"128 GB" is never broken', (tester) async {
      expect(
        keepStorage('iPhone 13, 128 GB, 8 GB / 1 TB, 5 G'),
        'iPhone 13, 128\u00A0GB, 8\u00A0GB / 1\u00A0TB, 5 G',
      );
    });
  });

  group('messages', () {
    testWidgets('mine at the right, theirs at the left', (tester) async {
      await pumpChat(tester, FakeChat());
      expect(
        tester.getTopRight(find.text('Hi, is it still there?')).dx,
        412 - 20 - 16,
      );
      expect(tester.getTopLeft(find.text('Yes, it is.')).dx, 20 + 16);
    });

    testWidgets('a short chat stands right above the quick replies', (
      tester,
    ) async {
      await pumpChat(tester, FakeChat());
      final last = tester.getRect(find.byType(ChatMessageBubble).first).bottom;
      final foot = tester.getRect(_messages).bottom;
      expect(foot - last, lessThan(20));
    });

    testWidgets('in a row of one person and one time, one time', (
      tester,
    ) async {
      const early = Duration(minutes: 9), late = Duration(minutes: 3);
      await pumpChat(
        tester,
        FakeChat()
          ..messages = [
            said(1, 'Hi', mine: true, ago: early),
            said(2, 'Still there?', mine: true, ago: early),
            said(3, 'Yes', ago: early),
            said(4, 'It is', ago: late),
            said(5, 'Come by', ago: late),
          ],
      );
      expect(find.text('9 min ago'), findsNWidgets(2));
      expect(find.text('3 min ago'), findsOneWidget);
      final time = tester.getTopLeft(find.text('3 min ago')).dy;
      expect(time, greaterThan(tester.getTopLeft(find.text('Come by')).dy));
    });

    testWidgets('a screen reader says who, what and when', (tester) async {
      final handle = tester.ensureSemantics();
      final shop = FakeChat()
        ..messages = [said(1, 'hi', mine: true), said(2, 'hello')];
      await pumpChat(tester, shop);
      expect(find.bySemanticsLabel('You: hi, Just now'), findsOne);
      final theirs = find.bySemanticsLabel('Test Seller 1: hello, Just now');
      expect(theirs, findsOne);
      expect(
        tester.getSemantics(theirs).flagsCollection.isLiveRegion,
        isFalse,
        reason: 'it was there before',
      );

      shop.messages = [...shop.messages, said(3, 'come by')];
      await nextRefresh(tester);
      expect(
        tester
            .getSemantics(
              find.bySemanticsLabel('Test Seller 1: come by, Just now'),
            )
            .flagsCollection
            .isLiveRegion,
        isTrue,
      );
      handle.dispose();
    });

    testWidgets('none yet: what to write, and the warning', (tester) async {
      final shop = FakeChat()..messages = [];
      await pumpChat(tester, shop);
      expect(
        find.text(
          'Ask whether the phone is still available, or request more photos.',
        ),
        findsOneWidget,
      );
      _hasNote();

      shop.role = 'seller';
      await nextRefresh(tester);
      expect(
        find.text('Say hello and answer the buyer’s questions.'),
        findsOneWidget,
      );
      _hasNote();
    });

    testWidgets('2000 letters and a long link stay on the page', (
      tester,
    ) async {
      await pumpChat(
        tester,
        FakeChat()
          ..messages = [
            said(1, 'I used it with a case. ' * 87, mine: true),
            said(2, 'https://shop.test/${'0123456789' * 12}'),
          ],
        size: const Size(360, 640),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.textContaining('https://')).width,
        lessThanOrEqualTo(288 - 32),
      );
    });
  });

  group('the refresh', () {
    testWidgets('does not move the page of somebody who reads further up', (
      tester,
    ) async {
      final shop = FakeChat()..messages = manyMessages(40);
      await pumpChat(tester, shop);
      expect(_place(tester).pixels, 0);
      expect(find.text('Message 40'), findsOneWidget);

      await tester.drag(_messages, const Offset(0, 600));
      await settleChat(tester);
      final place = _place(tester).pixels;
      expect(place, greaterThan(300));
      final seen = tester.getTopLeft(find.byType(ChatMessageBubble).at(3));

      // A minute later all of the times under the messages are others.
      for (final m in shop.messages) {
        m['sent_at'] = sentAgo(
          Duration(minutes: (40 - m['id'] as int) * 2 + 1),
        );
      }
      await nextRefresh(tester);
      expect(shop.asked, ['read 1', 'read 1']);
      expect(_place(tester).pixels, place);
      expect(tester.getTopLeft(find.byType(ChatMessageBubble).at(3)), seen);
    });

    testWidgets('goes to the newest message when there is a new one', (
      tester,
    ) async {
      final shop = FakeChat()..messages = manyMessages(40);
      await pumpChat(tester, shop);
      await tester.drag(_messages, const Offset(0, 600));
      await settleChat(tester);

      shop.messages = [...shop.messages, said(41, 'Come by at 6')];
      await nextRefresh(tester);
      expect(_place(tester).pixels, 0);
      expect(find.text('Come by at 6').hitTestable(), findsOneWidget);
    });
  });

  group('sending', () {
    testWidgets('the button is off without words and on with them', (
      tester,
    ) async {
      final shop = FakeChat();
      await pumpChat(tester, shop);
      expect(_isOn(tester, _send), isFalse);
      await tester.enterText(_box, '   ');
      await tester.pump();
      expect(_isOn(tester, _send), isFalse);
      await tester.enterText(_box, 'Can I come at 7?');
      await tester.pump();
      expect(_isOn(tester, _send), isTrue);
      expect(tester.widget<TextField>(_box).maxLength, 2000);

      shop.sendWait = Completer();
      await tester.tap(_send);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(_isOn(tester, _send), isFalse);
      expect(_isOn(tester, _offer), isFalse, reason: 'it waits');
      expect(_isOn(tester, loginButton('Still available?')), isFalse);

      shop.sendWait!.complete();
      await settleChat(tester);
      expect(shop.sent, ['Can I come at 7?']);
      expect(_typed(tester), isEmpty);
      expect(find.text('Can I come at 7?'), findsOneWidget);
      expect(_isOn(tester, _offer), isTrue);
    });

    testWidgets('that fails says why and keeps the words', (tester) async {
      await pumpChat(tester, FakeChat()..sendFails = 'No internet.');
      await tester.enterText(_box, 'Can I come at 7?');
      await tester.pump();
      await tester.tap(_send);
      await settleChat(tester);
      expect(find.text('No internet.'), findsOneWidget);
      expect(_typed(tester), 'Can I come at 7?');
      expect(_isOn(tester, _send), isTrue);
    });

    testWidgets('each quick reply sends the words it always sent', (
      tester,
    ) async {
      final shop = FakeChat();
      await pumpChat(tester, shop);
      for (final (label, words) in const [
        ('Still available?', 'Hi, is this phone still available?'),
        ('Offer ₹26,600', 'Hi, would you consider ₹26,600?'),
        ('Offer ₹25,200', 'Hi, would you consider ₹25,200?'),
      ]) {
        await tester.tap(loginButton(label));
        await settleChat(tester);
        expect(shop.sent.last, words);
      }
      expect(shop.sent, hasLength(3));
    });
  });

  group('the offer sheet', () {
    PrimaryButton button(WidgetTester tester) =>
        tester.widget(find.widgetWithText(PrimaryButton, 'Send offer'));
    String amount(WidgetTester tester) =>
        tester.widget<TextField>(_offerField).controller!.text;

    testWidgets('opens with a tenth less and sends the offer', (tester) async {
      final shop = FakeChat();
      await pumpChat(tester, shop);
      await tester.tap(_offer);
      await settleChat(tester);
      expect(find.text('Your offer amount'), findsOneWidget);
      expect(amount(tester), '25,200');

      await tester.enterText(_offerField, '2x7000');
      await tester.pump();
      expect(amount(tester), '27,000');
      await tester.tap(find.text('Send offer'));
      await settleChat(tester);
      expect(find.byType(BottomSheet), findsNothing);
      expect(shop.sent, ['Hi, would you consider ₹27,000 for this phone?']);
    });

    testWidgets('sends nothing for 0 or for no amount', (tester) async {
      final shop = FakeChat();
      await pumpChat(tester, shop);
      await tester.tap(_offer);
      await settleChat(tester);
      for (final nothing in const ['0', '', '000']) {
        await tester.enterText(_offerField, nothing);
        await tester.pump();
        expect(button(tester).onPressed, isNull, reason: '"$nothing"');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
      }
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.tap(loginButton('Close'));
      await settleChat(tester);
      expect(find.byType(BottomSheet), findsNothing);
      expect(shop.sent, isEmpty);
    });

    testWidgets('stays over the keyboard', (tester) async {
      await pumpChat(tester, FakeChat(), size: const Size(360, 640));
      await tester.tap(_offer);
      await settleChat(tester);
      await _keyboard(tester, 260);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.text('Send offer')).bottom, lessThan(380));
      expect(tester.getRect(_offerField).top, greaterThan(0));
    });
  });

  testWidgets('a closed chat has no box and no offers', (tester) async {
    await pumpChat(tester, FakeChat()..closed = true);
    expect(find.text('iCON closed this chat.'), findsOneWidget);
    expect(_box, findsNothing);
    expect(_offer, findsNothing);
    expect(find.byType(ChatQuickReplies), findsNothing);
    expect(find.text('Yes, it is.'), findsOneWidget);
    _hasNote();
  });

  group('little room', () {
    testWidgets(
      'the ad goes first, then the quick replies, and they come back',
      (tester) async {
        final shop = FakeChat()..messages = manyMessages(40);
        await pumpChat(tester, shop, size: const Size(360, 720));
        await tester.enterText(_box, 'Can I');
        await tester.drag(_messages, const Offset(0, 300));
        await settleChat(tester);
        final place = _place(tester).pixels;
        expect(place, greaterThan(0));

        var last = (card: true, quick: true, note: true);
        for (var keyboard = 0.0; keyboard <= 360; keyboard += 10) {
          await _keyboard(tester, keyboard);
          expect(tester.takeException(), isNull);
          final now = (
            card: find.byType(ChatAdCard).evaluate().isNotEmpty,
            quick: find.byType(ChatQuickReplies).evaluate().isNotEmpty,
            note: find
                .descendant(
                  of: _messages,
                  matching: find.byType(ChatSafetyNote),
                )
                .evaluate()
                .isEmpty,
          );
          expect(now.card && !now.quick, isFalse, reason: 'first the ad');
          expect(!last.card && now.card, isFalse);
          expect(!last.quick && now.quick, isFalse);
          expect(
            tester.getSize(_messages).height,
            greaterThanOrEqualTo(120),
            reason: 'keyboard $keyboard',
          );
          expect(
            tester.getRect(_box).bottom,
            lessThanOrEqualTo(720 - keyboard),
          );
          expect(_typed(tester), 'Can I');
          last = now;
        }
        expect(last.card, isFalse);
        expect(last.quick, isFalse);
        expect(_place(tester).pixels, place);

        await _keyboard(tester, 0);
        expect(find.byType(ChatAdCard), findsOneWidget);
        expect(find.byType(ChatQuickReplies), findsOneWidget);
        expect(_typed(tester), 'Can I');
        expect(_place(tester).pixels, place);
      },
    );

    testWidgets('the warning is never gone: it scrolls with the messages', (
      tester,
    ) async {
      await pumpChat(
        tester,
        FakeChat(),
        size: const Size(360, 640),
        keyboard: 330,
      );
      expect(
        find.descendant(of: _messages, matching: find.byType(ChatSafetyNote)),
        findsOneWidget,
      );
      await tester.drag(_messages, const Offset(0, 600));
      await settleChat(tester);
      _hasNote();
      expect(
        tester.getRect(find.byType(ChatSafetyNote)).top,
        greaterThanOrEqualTo(tester.getRect(_messages).top),
      );
    });

    testWidgets('a longer message leaves room for the messages', (
      tester,
    ) async {
      await pumpChat(
        tester,
        FakeChat(),
        size: const Size(360, 640),
        keyboard: 260,
      );
      for (final words in const ['One', 'One\nTwo\nThree\nFour\nFive']) {
        await tester.enterText(_box, words);
        await settleChat(tester);
        expect(tester.takeException(), isNull);
        expect(tester.getSize(_messages).height, greaterThanOrEqualTo(120));
        expect(find.text('Yes, it is.').hitTestable(), findsOneWidget);
      }
    });

    for (final (size, scale, keyboard) in const [
      (Size(320, 568), 1.0, 0.0),
      (Size(320, 568), 1.0, 250.0),
      (Size(360, 640), 1.3, 260.0),
      (Size(360, 640), 2.0, 0.0),
      (Size(360, 640), 2.0, 260.0),
      (Size(915, 412), 1.0, 0.0),
      (Size(915, 412), 1.0, 200.0),
      (Size(480, 1040), 1.0, 0.0),
    ]) {
      testWidgets('$size, words x$scale, keyboard $keyboard', (tester) async {
        final shop = FakeChat()
          ..otherName = 'Venkatanarasimharajuvaripeta Subramaniam Krishnan';
        shop.listing
          ..['title'] = 'Samsung Galaxy S24 Ultra 5G, 12 GB / 512 GB, with box'
          ..['price'] = 128999
          ..['is_inspected'] = true;
        await pumpChat(
          tester,
          shop,
          size: size,
          textScale: scale,
          keyboard: keyboard,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Yes, it is.').hitTestable(), findsOneWidget);
        expect(_box.hitTestable(), findsOneWidget);
        expect(
          tester.getRect(find.byType(ChatComposer)).bottom,
          lessThanOrEqualTo(size.height - keyboard),
        );
      });
    }
  });

  group('opened', () {
    testWidgets('from an ad: that ad is there at once', (tester) async {
      final shop = FakeChat()..wait = Completer();
      final login = FakeLogin();
      await login.saveToken('a');
      await pumpChat(
        tester,
        shop,
        page: ChangeNotifierProvider(
          create: (_) => AuthState(login),
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => openChatForListing(context, shop.listing),
              child: const Text('Chat with the seller'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Chat with the seller'));
      await settleChat(tester);
      expect(shop.asked, ['open 5']);
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text('₹28,000'), findsOneWidget);
      expect(_offer, findsNothing);

      shop.wait!.complete();
      shop.wait = null;
      await settleChat(tester);
      expect(find.text('Test Seller 1'), findsOneWidget);
      expect(_offer, findsOneWidget);
    });

    testWidgets('from a chat number, as the list and a notification do', (
      tester,
    ) async {
      final shop = FakeChat();
      await pumpChat(tester, shop);
      expect(shop.asked, ['read 1']);
      expect(find.text('Test Seller 1'), findsOneWidget);
    });
  });
}
