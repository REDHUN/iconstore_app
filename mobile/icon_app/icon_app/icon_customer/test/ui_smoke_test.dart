import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:icon_customer/core/app_prefs.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:icon_customer/screens/login/login_screen.dart';
import 'package:icon_customer/screens/repair_issues/repair_issues_screen.dart';
import 'package:icon_customer/screens/repair_booking/repair_booking_screen.dart';
import 'package:icon_customer/screens/repair_landing/repair_landing_screen.dart';
import 'package:icon_customer/screens/chat_list/chat_list_screen.dart';
import 'package:icon_customer/screens/chat_thread/chat_thread_screen.dart';
import 'package:icon_customer/screens/listing_details/listing_details_screen.dart';
import 'package:icon_customer/common/widgets/design/icon_navigation.dart';
import 'package:icon_customer/screens/account/account_screen.dart';
import 'package:icon_customer/screens/shell/main_shell_view_model.dart';
import 'package:icon_customer/screens/market/market_screen.dart';
import 'package:icon_customer/screens/saved_listings/saved_listings_screen.dart';
import 'package:icon_customer/screens/sell_requests/sell_requests_screen.dart';
import 'package:icon_customer/screens/sell_start/sell_start_screen.dart';
import 'package:icon_customer/screens/my_listings/my_listings_screen.dart';
import 'package:icon_customer/screens/post_listing/post_listing_screen.dart';
import 'package:icon_customer/screens/product_details/product_details_screen.dart';
import 'package:icon_customer/screens/product_list/product_list_screen.dart';
import 'package:icon_customer/screens/shop/shop_screen.dart';
import 'package:icon_customer/screens/sell_request_detail/sell_request_detail_screen.dart';
import 'package:icon_customer/screens/stores/stores_screen.dart';
import 'package:icon_customer/common/widgets/marketplace_widgets.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:icon_customer/common/widgets/shimmer.dart';
import 'package:provider/provider.dart';

final _models = [
  for (final n in [
    'iPhone 16 Pro Max',
    'iPhone 16',
    'iPhone 15 Pro Max',
    'Galaxy S24 Ultra',
  ])
    {
      'id': n.length,
      'display_name': n,
      'image': null,
      'max_buyback_price': 118000,
    },
];
final _products = [
  for (final n in ['iPhone 11', 'iPhone 12 Pro Max 256GB', 'Galaxy S22'])
    {
      'id': n.length,
      'name': n,
      'image': null,
      'price': 17999,
      'new_price': 64900,
      'saving_pct': 72,
      'warranty_months': 6,
    },
];

final _listing = {
  'id': 7,
  'title': 'iPhone 13, 128 GB, blue — barely used, with box',
  'price': 32500,
  'condition': 'like_new',
  'condition_label': 'Like new',
  'city': 'Kochi',
  'storage': '4 / 128 GB',
  'brand': 'Apple',
  'brand_id': 1,
  'model': 'Apple iPhone 13',
  'model_id': 3,
  'image': null,
  'image_count': 3,
  'state': 'active',
  'state_label': 'Active',
  'published_at': '2026-12-03 10:00:00',
  'is_mine': false,
  'is_inspected': true,
  'is_saved': false,
};

dynamic _route(http.Request r) {
  final p = r.url.path.replaceFirst('/api/v1', '');
  if (p == '/market/listings')
    return {
      'items': [
        _listing,
        {..._listing, 'id': 8, 'state': 'sold'},
      ],
      'has_more': false,
      'brands': [
        {'id': 1, 'name': 'Apple'},
      ],
      'cities': [
        {'name': 'Kochi', 'count': 2},
      ],
    };
  if (p == '/market/threads') {
    return {
      'items': [
        {
          'id': 1,
          'role': 'buyer',
          'other_name': 'Anu',
          'unread': 2,
          'last_message': 'Still available?',
          'last_message_at': '2026-12-04 09:00:00',
          'is_closed': false,
          'listing': {
            'id': 7,
            'title': _listing['title'],
            'price': 32500,
            'image': null,
            'state': 'active',
            'state_label': 'Active',
            'is_inspected': true,
          },
        },
      ],
      'unread': 2,
    };
  }
  if (p == '/market/threads/unread') return {'unread': 2};
  if (p.startsWith('/market/threads/')) {
    return {
      'id': 1,
      'role': 'buyer',
      'other_name': 'Anu',
      'unread': 0,
      'last_message': 'Still available?',
      'last_message_at': '2026-12-04 09:00:00',
      'is_closed': false,
      'listing': {
        'id': 7,
        'title': _listing['title'],
        'price': 32500,
        'image': null,
        'state': 'active',
        'state_label': 'Active',
        'is_inspected': true,
      },
      'messages': [
        {
          'id': 1,
          'body': 'Hi, is this still available?',
          'mine': true,
          'sent_at': '2026-12-04 08:50:00',
          'is_read': true,
        },
        {
          'id': 2,
          'body': 'Yes, it is.',
          'mine': false,
          'sent_at': '2026-12-04 09:00:00',
          'is_read': false,
        },
      ],
    };
  }
  if (p == '/market/saved') return [_listing];
  if (p == '/market/my-listings')
    return [
      {..._listing, 'is_mine': true},
      {..._listing, 'id': 8, 'state': 'sold', 'state_label': 'Sold'},
    ];
  if (p.startsWith('/market/listings/')) {
    return {
      ..._listing,
      'is_mine': p.endsWith('/8'),
      'description': 'Battery 89%. No scratches. Bill and box included.',
      'age': '1–2 years',
      'has_bill': true,
      'has_box': true,
      'images': [],
      'seller': {
        'name': 'Anu',
        'member_since': '2026-01-10 08:00:00',
        'active_listings': 2,
      },
      'contact': {'phone': '9876500022', 'whatsapp': true},
      'view_count': 12,
      'contact_count': 3,
      'favourite_count': 4,
      'inspection_note': 'Battery health 92%.',
      'inspected_on': '2026-11-30',
    };
  }
  if (p == '/home') {
    return {
      'sell_models': _models,
      'deals': _products,
      'market_listings': [_listing],
      'repair_issues': [
        for (final n in [
          'Screen',
          'Battery',
          'Back panel',
          'Charging port',
          'Back camera',
          'Front camera',
          'Speaker',
          'Microphone',
        ])
          {'id': n.length, 'name': n},
      ],
    };
  }
  if (p == '/stores') {
    return [
      for (final n in ['iCON Koramangala', 'iCON Indiranagar'])
        {
          'id': n.length,
          'name': n,
          'address': '$n, Bengaluru',
          'city': 'Bengaluru',
          'phone': '9876500011',
          'opening_hours': '10 AM - 8 PM',
          'map_url': null,
          'image': null,
          'offers_sell': true,
          'offers_buy': true,
          'offers_repair': true,
        },
    ];
  }
  if (p == '/repair/issues') {
    return [
      for (final n in [
        'Screen',
        'Battery',
        'Back panel',
        'Charging port',
        'Back camera',
        'Front camera',
        'Speaker',
        'Water damage',
      ])
        {
          'id': n.length,
          'name': n,
          'icon': 'fa-wrench',
          'description': null,
          'warranty_months': 6,
        },
    ];
  }
  if (p == '/brands') {
    return [
      for (final n in [
        'Apple',
        'Samsung',
        'OnePlus',
        'Xiaomi',
        'Google',
        'vivo',
        'Motorola',
      ])
        {'id': n.length, 'name': n, 'logo': null},
    ];
  }
  if (p == '/repair/series') {
    return ['iPhone 16', 'iPhone 15'];
  }
  if (p == '/models') return _models;
  if (p.startsWith('/models/')) {
    return {
      'id': 9,
      'display_name': 'Google Pixel 9 Pro',
      'image': null,
      'variants': [
        {'id': 1, 'name': '16 GB / 256 GB', 'max_price': 61000},
      ],
      'repair_prices': [
        for (final n in [
          'Screen replacement',
          'Battery replacement',
          'Water damage treatment',
        ])
          {
            'id': n.length,
            'issue': {'name': n},
            'price': 22399,
            'compare_price': 30249,
            'part_quality': 'OEM',
            'warranty_months': 6,
            'duration': '60 min',
          },
      ],
    };
  }
  if (p == '/shop/home') {
    return {
      'banners': [
        {
          'id': 1,
          'badge': 'YEAR-END SALE',
          'headline': 'Up to 50% off certified phones',
          'subtitle': 'Every phone tested on 50+ points',
          'cta_label': 'Shop now',
          'image': null,
          'bg_color': '#FF7A3D',
          'bg_color_end': '#F2621C',
          'text_color': '#FFFFFF',
          'action': 'products',
          'category_id': null,
          'brand_id': null,
          'product_id': null,
          'url': null,
        },
        {
          'id': 2,
          'badge': 'APPLE WEEK',
          'headline': 'iPhones from ₹18,999',
          'subtitle': null,
          'cta_label': 'See iPhones',
          'image': null,
          'bg_color': '#5B4BD8',
          'bg_color_end': '#3A2EA6',
          'text_color': '#FFFFFF',
          'action': 'category',
          'category_id': 1,
          'brand_id': null,
          'product_id': null,
          'url': null,
        },
      ],
      'categories': [
        for (final n in [
          'Apple',
          'Samsung',
          'OnePlus',
          'Under 15K',
          'Flagships',
        ])
          {
            'id': n.length,
            'name': n,
            'subtitle': 'from ₹8,999',
            'image': null,
            'color': '#E9E4F7',
            'product_count': 4,
          },
      ],
      'deals': _products,
      'brands': [
        {'id': 1, 'name': 'Apple'},
        {'id': 2, 'name': 'Samsung'},
      ],
      'total': 6,
      'usps': [
        {'icon': 'warranty', 'label': '12-month warranty'},
        {'icon': 'replacement', 'label': '7-day replacement'},
        {'icon': 'delivery', 'label': 'Free delivery'},
      ],
    };
  }
  if (p == '/shop/products')
    return {
      'items': _products,
      'brands': [
        {'id': 1, 'name': 'Apple'},
        {'id': 2, 'name': 'Samsung'},
      ],
      'has_more': false,
    };
  if (p.startsWith('/shop/products/')) {
    return {
      'id': 1,
      'name': 'Apple iPhone 16',
      'image': null,
      'price': 62999,
      'new_price': 79900,
      'warranty_months': 12,
      'attributes': [
        {
          'id': 1,
          'name': 'Condition',
          'values': [
            {'id': 11, 'name': 'Fair', 'price_extra': 0},
            {'id': 12, 'name': 'Good', 'price_extra': 3800},
            {'id': 13, 'name': 'Excellent', 'price_extra': 7600},
          ],
        },
        {
          'id': 2,
          'name': 'Colour',
          'values': [
            {'id': 21, 'name': 'Black', 'color': '#1E1E22'},
            {'id': 22, 'name': 'White', 'color': '#F4F4F0'},
            {'id': 23, 'name': 'Blue', 'color': '#4F6FB8'},
          ],
        },
      ],
      'variants': [
        {
          'product_id': 1,
          'value_ids': [11, 23],
          'price': 62999,
          'in_stock': true,
        },
        {
          'product_id': 2,
          'value_ids': [12, 21],
          'price': 66799,
          'in_stock': true,
        },
        {
          'product_id': 3,
          'value_ids': [11, 21],
          'price': 62999,
          'in_stock': false,
        },
      ],
      'specs': {
        'os': 'iOS 18',
        'processor': 'A18',
        'display': '6.1″ Super Retina XDR OLED',
        'battery': null,
      },
    };
  }
  return {};
}

/// The tappable cell of a bottom-bar destination.
///
/// Only the selected tab draws its own label; the rest keep theirs in the tree
/// clipped to zero width, so tapping the [Text] itself lands on whatever sits
/// at that offset instead. The enclosing [InkWell] is the real target.
Finder _navTab(Finder bar, String label) => find
    .ancestor(
      of: find.descendant(of: bar, matching: find.text(label)),
      matching: find.byType(InkWell),
    )
    .first;

Future<void> _show(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthState()),
        ChangeNotifierProvider(create: (_) => CartState()),
        ChangeNotifierProvider(create: (_) => MarketState()),
      ],
      child: MaterialApp(theme: buildTheme(), home: child),
    ),
  );
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  final client = MockClient(
    (r) async => http.Response(
      jsonEncode({'ok': true, 'data': _route(r)}),
      200,
      headers: {'content-type': 'application/json'},
    ),
  );

  final screens = <String, Widget Function()>{
    'shell/home': () => const MainShell(),
    'market': () => const MarketScreen(),
    'listing (buyer)': () => const ListingScreen(listingId: 7),
    'listing (owner)': () => const ListingScreen(listingId: 8),
    'my ads': () => const MyListingsScreen(),
    'chats': () => const ChatListScreen(),
    'chat thread': () => const ChatThreadScreen(threadId: 1),
    'post ad': () => const PostListingScreen(),
    'shop': () => const ShopScreen(),
    'shop list': () => const ProductListScreen(title: 'All phones'),
    'shop category': () =>
        const ProductListScreen(categoryId: 5, title: 'Apple'),
    'product': () => const ProductScreen(productId: 1),
    'repair issues': () => const RepairIssuesScreen(modelId: 9),
    'repair picker': () => const RepairStartScreen(),
    'sell picker': () => const SellStartScreen(),
    'sell requests': () => const SellRequestsScreen(),
    'saved ads': () => const SavedListingsScreen(),
    'account': () => const AccountScreen(),
    'login': () => const LoginScreen(),
  };
  for (final e in screens.entries) {
    testWidgets('renders ${e.key} without layout errors', (tester) async {
      await http.runWithClient(() => _show(tester, e.value()), () => client);
      expect(tester.takeException(), isNull);
    });
  }

  // A screen pushed as its own route has to bring its own Scaffold. Nothing
  // throws when it does not -- Flutter just draws the text on black with a
  // yellow underline, which no assertion about exceptions will ever catch.
  final pushedRoots = <String, Widget Function()>{
    'saved ads': () => const SavedListingsScreen(),
    'sell requests': () => const SellRequestsScreen(),
    'sell picker': () => const SellStartScreen(),
    'my ads': () => const MyListingsScreen(),
    'chats': () => const ChatListScreen(),
    'account': () => const AccountScreen(),
  };
  for (final e in pushedRoots.entries) {
    testWidgets('${e.key} brings its own Scaffold', (tester) async {
      await http.runWithClient(() => _show(tester, e.value()), () => client);
      expect(
        find.byType(Scaffold),
        findsAtLeastNWidgets(1),
        reason: '${e.key} is pushed as a route and must stand on its own',
      );
    });
  }

  testWidgets('one bar reaches every destination and is never swapped', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await _show(tester, const MainShell());
      final bar = find.byType(IconBottomNavigation);
      expect(bar, findsOneWidget);

      // Each destination, its own root, and the bar still whole underneath.
      // 'Sell' had no entry point anywhere in the app before this change.
      // Account is deliberately not here: it came off the bar and lives in
      // the Store header instead, which the next test covers.
      for (final (label, root) in [
        ('Store', 'Shop by category'),
        ('Market', 'Marketplace'),
        ('Repair', 'What needs fixing?'),
        ('Sell', 'Sell your phone'),
        ('Account', 'My orders'),
      ]) {
        await tester.tap(_navTab(bar, label));
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(
          find.text(root),
          findsAtLeastNWidgets(1),
          reason: '$label should show $root',
        );
        // The whole point of the change: the bottom of the screen means the
        // same thing everywhere. Repair used to remove this bar and Market
        // used to replace it with five tabs of its own.
        expect(bar, findsOneWidget, reason: '$label must keep the shell bar');
        for (final other in ['Store', 'Market', 'Repair', 'Sell', 'Account']) {
          expect(
            find.descendant(of: bar, matching: find.text(other)),
            findsOneWidget,
            reason: '$other must still be one tap away from $label',
          );
        }
      }
    }, () => client);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the account is on the bar and also reachable from the header', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await _show(tester, const MainShell());
      final bar = find.byType(IconBottomNavigation);

      expect(
        find.descendant(of: bar, matching: find.text('Account')),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Account'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('My orders'), findsAtLeastNWidgets(1));
    }, () => client);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one bar keeps the service switcher on the three services', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await _show(tester, const MainShell());
      final bar = find.byType(IconBottomNavigation);
      final switcher = find.byType(IconServiceSwitcher);

      Future<void> open(String label) async {
        await tester.tap(_navTab(bar, label));
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      // Both ways of switching service are available at the same time, and
      // exactly one switcher is on screen - never two, never none.
      for (final service in ['Store', 'Market', 'Repair']) {
        await open(service);
        expect(
          switcher,
          findsOneWidget,
          reason: '$service should offer the service switcher',
        );
        expect(bar, findsOneWidget, reason: '$service must keep the shell bar');
      }

      // Sell is not a service, so a switcher there would have nothing
      // selected.
      for (final other in ['Sell']) {
        await open(other);
        expect(
          switcher,
          findsNothing,
          reason: '$other is not a service and should have no switcher',
        );
      }

      // The two controls share one piece of state: switching with the top
      // control moves the screen, and the bottom bar agrees about where we are.
      await open('Store');
      await tester.tap(
        find.descendant(of: switcher, matching: find.text('Repair')),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('What needs fixing?'), findsAtLeastNWidgets(1));
      expect(switcher, findsOneWidget);
      expect(bar, findsOneWidget);
    }, () => client);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'repair: tapping an issue navigates to Select Brand then Select Model',
    (tester) async {
      await http.runWithClient(() async {
        await _show(tester, const RepairStartScreen());
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(find.text('What needs fixing?'), findsOneWidget);

        await tester.tap(find.text('Screen').first);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(find.text('Select Brand'), findsAtLeastNWidgets(1));
        expect(find.text('Service: '), findsOneWidget);
        expect(find.text('Screen'), findsAtLeastNWidgets(1));

        await tester.tap(find.text('Apple').last);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(find.text('Select Model'), findsAtLeastNWidgets(1));
        expect(find.text('iPhone 16'), findsAtLeastNWidgets(1));
        expect(
          find.text(_models.first['display_name'] as String),
          findsOneWidget,
        );
      }, () => client);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('repair: the store option shows store branches when selected', (
    tester,
  ) async {
    await http.runWithClient(() async {
      // The place selector sits on the booking step, not on the landing
      // screen: step one only picks the fault and the phone.
      await _show(
        tester,
        const RepairBookingScreen(
          model: {'id': 1, 'name': 'iPhone 16', 'display_name': 'Apple iPhone 16'},
          prices: [
            {
              'id': 1,
              'price': 27999,
              'issue': {'id': 1, 'name': 'Screen Replacement'},
            },
          ],
        ),
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      // Doorstep is the default, so the address fields are what shows first.
      expect(find.text('Where should we fix it?'), findsOneWidget);

      final store = find.text('At an iCON store');
      await tester.scrollUntilVisible(
        store,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(store);
      await tester.pump();
      await tester.tap(store);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      final branch = find.text('iCON Koramangala');
      expect(branch, findsOneWidget);
      await tester.ensureVisible(branch);
      await tester.pump();
      await tester.tap(branch);
      await tester.pump();
      expect(find.text('iCON Indiranagar'), findsOneWidget);
    }, () => client);
    expect(tester.takeException(), isNull);
  });

  testWidgets('post ad: validation asks for a photo first', (tester) async {
    await http.runWithClient(() async {
      await _show(tester, const PostListingScreen());
      await tester.tap(find.text('Post my ad'));
      await tester.pump();
      expect(find.text('Add at least one photo of your phone'), findsOneWidget);
    }, () => client);
    expect(tester.takeException(), isNull);
  });

  testWidgets('owner sees edit / mark as sold, buyer sees call / WhatsApp', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await _show(tester, const ListingScreen(listingId: 8));
      expect(find.text('Mark as sold'), findsOneWidget);
      await _show(tester, ListingScreen(key: UniqueKey(), listingId: 7));
      expect(find.text('Chat with seller'), findsOneWidget);
      expect(find.byTooltip('Call the seller'), findsOneWidget);
      expect(find.byTooltip('WhatsApp'), findsOneWidget);
      expect(find.text('iCON inspected'), findsWidgets);
    }, () => client);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the classic layout still has all three of its bars', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await _show(tester, const MainShell(style: NavStyle.classic));

      // Layer one: Home / Search / Profile.
      final bar = find.byType(IconBottomNavigation);
      expect(bar, findsOneWidget);
      for (final label in ['Home', 'Search', 'Profile']) {
        expect(find.descendant(of: bar, matching: find.text(label)), findsOne);
      }
      // Layer two: the segmented service switcher.
      expect(find.byType(IconServiceSwitcher), findsOneWidget);

      // Layer three: Marketplace swaps in a bar of its own.
      await tester.tap(find.text('Marketplace').last);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      for (final label in ['Browse', 'Chats', 'My ads', 'Saved']) {
        expect(find.text(label), findsAtLeastNWidgets(1), reason: label);
      }
      expect(find.byTooltip('Post an ad'), findsOneWidget);
      // ...and the shell's own bar is gone while it is open.
      expect(
        find.descendant(of: bar, matching: find.text('Home')),
        findsNothing,
      );
    }, () => client);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the classic market bar switches between its four tabs', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await _show(tester, const MarketScreen(classicBar: true));
      expect(find.text('Marketplace'), findsOneWidget);
      for (final (tab, heading) in [
        ('Chats', 'Your conversations about phones'),
        ('Saved', 'Phones you tapped the heart on'),
        ('My ads', 'Seller hub'),
      ]) {
        await tester.tap(find.text(tab));
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(
          find.text(heading),
          findsOneWidget,
          reason: 'tapping $tab should show its tab',
        );
      }
      // Embedded, these tabs must NOT draw a back button -- there is nothing
      // to go back to, and they are not routes here.
      expect(find.byTooltip('Back'), findsNothing);
    }, () => client);
    expect(tester.takeException(), isNull);
  });

  testWidgets('market is the feed; its bar became header actions', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await _show(tester, const MarketScreen());
      expect(find.text('Marketplace'), findsOneWidget);
      expect(find.text('All India'), findsOneWidget);

      // The five-slot bar with the lime (+) is gone.
      for (final gone in ['Browse', 'My ads', 'Saved']) {
        expect(
          find.text(gone),
          findsNothing,
          reason: '$gone was a tab of the removed market bar',
        );
      }
      // What it carried is still one tap away, in the header.
      expect(find.byTooltip('Chats'), findsOneWidget);
      expect(find.byTooltip('Post an ad'), findsOneWidget);
    }, () => client);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the per-user lists are gathered under Account', (tester) async {
    await http.runWithClient(() async {
      await _show(tester, const AccountScreen());
      // Saved ads and my ads came off the market bar; sell requests had no
      // entry point at all.
      for (final tile in [
        'My orders',
        'My marketplace ads',
        'Saved ads',
        'Sell requests',
        'Repairs',
      ]) {
        expect(find.text(tile), findsOneWidget, reason: tile);
      }
    }, () => client);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the heart fills once the ad is saved', (tester) async {
    final market = MarketState();
    await http.runWithClient(() async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthState()),
            ChangeNotifierProvider(create: (_) => CartState()),
            ChangeNotifierProvider<MarketState>.value(value: market),
          ],
          child: MaterialApp(
            theme: buildTheme(),
            home: Scaffold(body: ListingCard(listing: Map.of(_listing))),
          ),
        ),
      );
      await tester.pump();
      expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
      market.syncSaved([
        {..._listing, 'is_saved': true},
      ]);
      await tester.pump();
      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    }, () => client);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loading states render shimmers without layout errors', (
    tester,
  ) async {
    final slowClient = MockClient(
      (r) => Future.delayed(
        const Duration(milliseconds: 500),
        () => http.Response(
          jsonEncode({'ok': true, 'data': _route(r)}),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
    final loadingScreens = <Widget Function()>[
      () => const ShopScreen(),
      () => const ProductListScreen(title: 'All phones'),
      () => const ProductScreen(productId: 1),
      () => const MarketScreen(),
      () => const ListingScreen(listingId: 7),
      () => const RepairStartScreen(),
      () => const RepairIssuesScreen(modelId: 9),
      () => const StoresScreen(),
      () => const SellRequestDetail(id: 1),
    ];
    for (final build in loadingScreens) {
      await http.runWithClient(() async {
        await _show(tester, build());
        expect(find.byType(Shimmer), findsWidgets);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 600));
      }, () => slowClient);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'tapping recently viewed opens product without duplicate hero errors',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await AppPrefs.addRecentProduct(
        Map<String, dynamic>.from(_products.first),
      );
      await http.runWithClient(() async {
        await _show(tester, const ShopScreen());
        await tester.dragUntilVisible(
          find.text('Recently viewed'),
          find.byType(CustomScrollView).first,
          const Offset(0, -300),
        );
        await tester.pump();
        await tester.tap(find.text('iPhone 11').last);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(find.byType(ProductScreen), findsOneWidget);
      }, () => client);
      expect(tester.takeException(), isNull);
    },
  );
}
