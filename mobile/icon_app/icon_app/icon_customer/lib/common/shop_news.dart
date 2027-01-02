import 'package:flutter/material.dart';

import '../screens/chat_thread/chat_thread_screen.dart';
import '../screens/listing_details/listing_details_screen.dart';
import '../screens/order_detail/order_detail_screen.dart';
import '../screens/product_details/product_details_screen.dart';
import '../screens/repair_detail/repair_detail_screen.dart';
import '../screens/sell_request_detail/sell_request_detail_screen.dart';
import '../ui/components/app_glyph.dart';
import 'open_pages.dart';

/// What [data] is about: that of a push message, or a row of the notifications.
NewsSubject newsSubject(Map<String, dynamic> data) => (
  model: data['res_model']?.toString(),
  id: int.tryParse('${data['res_id'] ?? ''}'),
);

/// The page of what a piece of news is about. Null when the app has none.
Widget? newsPage(NewsSubject about) {
  final id = about.id;
  if (id == null) return null;
  return switch (about.model) {
    NewsModel.order => OrderDetail(id: id),
    NewsModel.sellRequest => SellRequestDetail(id: id),
    NewsModel.repair => RepairDetail(id: id),
    NewsModel.chat => ChatThreadScreen(threadId: id),
    NewsModel.ad => ListingScreen(listingId: id),
    // "Back in stock": the id is the phone, not the variant.
    NewsModel.phone => ProductScreen(productId: id),
    _ => null,
  };
}

AppGlyph newsGlyph(NewsSubject about) => switch (about.model) {
  NewsModel.order => AppGlyph.truck,
  NewsModel.repair => AppGlyph.repair,
  NewsModel.sellRequest => AppGlyph.rupee,
  NewsModel.chat => AppGlyph.message,
  NewsModel.ad => AppGlyph.tag,
  _ => AppGlyph.bell,
};
