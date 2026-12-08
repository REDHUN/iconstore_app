import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../account/account_screen.dart';
import '../../cart/cart_screen.dart';
import '../../market/market_screen.dart';
import '../../notifications/notifications_screen.dart';
import '../../orders/orders_screen.dart';
import '../../product_details/product_details_screen.dart';
import '../../product_list/product_list_screen.dart';
import '../../repair_landing/repair_landing_screen.dart';
import '../../search/search_screen.dart';
import '../../sell_start/sell_start_screen.dart';
import '../../shell/main_shell_screen.dart';
import '../models/home_layout_model.dart';

/// Centralized, validated navigation handler for server-driven home actions.
class HomeNavigator {
  const HomeNavigator._();

  static const _allowedSchemes = {'http', 'https'};

  static Future<void> handleAction(
    BuildContext context,
    NavActionModel action, {
    VoidCallback? onReturn,
    String? heroScope,
    Map<String, dynamic>? product,
  }) async {
    Future<void> push(Widget screen) async {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
      onReturn?.call();
    }

    switch (action.type) {
      case 'none':
        return;

      case 'product':
        final id = action.targetId;
        if (id == null || id <= 0) return;
        await push(
          ProductScreen(
            productId: id,
            heroTag: heroScope == null ? null : 'product-image-$heroScope-$id',
          ),
        );

      case 'collection':
        final id = action.targetId;
        if (id == null || id <= 0) return;
        await push(
          ProductListScreen(
            collectionId: id,
            title: action.title ?? 'Collection',
          ),
        );

      case 'category':
        await push(
          ProductListScreen(
            categoryId: action.targetId,
            categoryPhoneType: action.phoneType,
            phoneType: action.phoneType,
            title: action.title ?? 'Category',
          ),
        );

      case 'brand':
        final id = action.targetId;
        if (id == null || id <= 0) return;
        await push(
          ProductListScreen(brandId: id, title: action.title ?? 'Brand'),
        );

      case 'price_range':
        await push(
          ProductListScreen(
            minPrice: action.minPrice,
            maxPrice: action.maxPrice,
            title: action.title ?? 'Phones by Budget',
            initialSort: 'price_asc',
          ),
        );

      case 'condition':
        await push(
          ProductListScreen(
            phoneType: action.phoneType,
            title: action.title ?? 'Phones',
          ),
        );

      case 'search':
        await push(SearchScreen(initialQuery: action.query));

      case 'products':
        await push(ProductListScreen(title: action.title ?? 'All phones'));

      case 'screen':
        await _openAppScreen(context, action.screen, push);

      case 'url':
        final raw = action.url;
        if (raw == null) return;
        final uri = Uri.tryParse(raw);
        if (uri == null ||
            !_allowedSchemes.contains(uri.scheme.toLowerCase()) ||
            uri.host.isEmpty) {
          return;
        }
        await launchUrl(uri, mode: LaunchMode.externalApplication);

      default:
        // Unknown navigation targets fail safely without crashing.
        return;
    }
  }

  static Future<void> _openAppScreen(
    BuildContext context,
    String? screen,
    Future<void> Function(Widget) push,
  ) async {
    switch (screen) {
      case 'store':
        MainShell.goToSection(context, 0);
      case 'market':
        MainShell.goToSection(context, 1);
        if (Navigator.canPop(context)) return;
        // Fallback when outside shell
        await push(const MarketScreen());
      case 'repair':
        MainShell.goToSection(context, 2);
        await push(const RepairStartScreen());
      case 'sell':
        await push(const SellStartScreen());
      case 'cart':
        await push(const CartScreen());
      case 'orders':
        await push(const OrdersScreen());
      case 'notifications':
        await push(const NotificationsScreen());
      case 'account':
        await push(const AccountScreen());
      default:
        return;
    }
  }
}
