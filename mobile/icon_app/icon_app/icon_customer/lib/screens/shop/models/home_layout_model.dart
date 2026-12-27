import 'dart:convert';

/// Strongly typed, resilient models for the server-driven iCON Store home page.
///
/// Every factory tolerates missing, null, or unexpected types so a malformed
/// optional field from an older or newer backend never crashes the home screen.

int _asInt(Object? value, int fallback) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

int? _asNullableInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double _asDouble(Object? value, double fallback) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

double? _asNullableDouble(Object? value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

bool _asBool(Object? value, bool fallback) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final v = value.toLowerCase().trim();
    if (v == 'true' || v == '1') return true;
    if (v == 'false' || v == '0') return false;
  }
  return fallback;
}

String? _asStr(Object? value) {
  if (value == null) return null;
  final s = '$value'.trim();
  return s.isEmpty || s == 'false' || s == 'null' ? null : s;
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return const {};
}

List<Map<String, dynamic>> _asMapList(Object? value) {
  if (value is! List) return const [];
  return [
    for (final e in value)
      if (e is Map) Map<String, dynamic>.from(e),
  ];
}

DateTime? _parseServerDateTime(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final normalized = raw.contains('T') ? raw : raw.replaceFirst(' ', 'T');
  final withZone = (normalized.endsWith('Z') || normalized.contains('+'))
      ? normalized
      : '${normalized}Z';
  return DateTime.tryParse(withZone)?.toUtc();
}

/// Centralized navigation action payload from the backend.
class NavActionModel {
  final String type;
  final int? targetId;
  final String? title;
  final String? phoneType;
  final double? minPrice;
  final double? maxPrice;
  final String? query;
  final String? screen;
  final String? url;

  const NavActionModel({
    this.type = 'none',
    this.targetId,
    this.title,
    this.phoneType,
    this.minPrice,
    this.maxPrice,
    this.query,
    this.screen,
    this.url,
  });

  factory NavActionModel.fromJson(Object? raw) {
    final map = _asMap(raw);
    return NavActionModel(
      type: _asStr(map['type']) ?? 'none',
      targetId: _asNullableInt(map['target_id']),
      title: _asStr(map['title']),
      phoneType: _asStr(map['phone_type']),
      minPrice: _asNullableDouble(map['min_price']),
      maxPrice: _asNullableDouble(map['max_price']),
      query: _asStr(map['query']),
      screen: _asStr(map['screen']),
      url: _asStr(map['url']),
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type,
    if (targetId != null) 'target_id': targetId,
    if (title != null) 'title': title,
    if (phoneType != null) 'phone_type': phoneType,
    if (minPrice != null) 'min_price': minPrice,
    if (maxPrice != null) 'max_price': maxPrice,
    if (query != null) 'query': query,
    if (screen != null) 'screen': screen,
    if (url != null) 'url': url,
  };
}

class HomeCampaignModel {
  final int id;
  final String name;
  final String? badgeText;
  final String? discountLabel;
  final String? bgColor;
  final String? textColor;
  final DateTime? dateStart;
  final DateTime? dateEnd;
  final Map<String, dynamic>? banner;

  const HomeCampaignModel({
    required this.id,
    required this.name,
    this.badgeText,
    this.discountLabel,
    this.bgColor,
    this.textColor,
    this.dateStart,
    this.dateEnd,
    this.banner,
  });

  bool isActiveAt(DateTime utcNow) {
    if (dateStart != null && utcNow.isBefore(dateStart!)) return false;
    if (dateEnd != null && utcNow.isAfter(dateEnd!)) return false;
    return true;
  }

  factory HomeCampaignModel.fromJson(Map<String, dynamic> map) {
    return HomeCampaignModel(
      id: _asInt(map['id'], 0),
      name: _asStr(map['name']) ?? '',
      badgeText: _asStr(map['badge_text']),
      discountLabel: _asStr(map['discount_label']),
      bgColor: _asStr(map['bg_color']),
      textColor: _asStr(map['text_color']),
      dateStart: _parseServerDateTime(_asStr(map['date_start'])),
      dateEnd: _parseServerDateTime(_asStr(map['date_end'])),
      banner: map['banner'] is Map
          ? Map<String, dynamic>.from(map['banner'] as Map)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (badgeText != null) 'badge_text': badgeText,
    if (discountLabel != null) 'discount_label': discountLabel,
    if (bgColor != null) 'bg_color': bgColor,
    if (textColor != null) 'text_color': textColor,
    if (dateStart != null) 'date_start': dateStart!.toIso8601String(),
    if (dateEnd != null) 'date_end': dateEnd!.toIso8601String(),
    if (banner != null) 'banner': banner,
  };
}

class HomeSectionConfig {
  final String cardStyle;
  final String cardSize;
  final int columns;
  final int limit;
  final double? cardWidth;
  final bool showHeader;
  final bool showViewAll;
  final String viewAllLabel;
  final bool showRanking;
  final bool showDiscount;
  final String? editorialLabel;
  final String? bgColor;
  final String? bgColorEnd;
  final String? accentColor;
  final String? textColor;
  final double aspectRatio;
  final double paddingTop;
  final double paddingBottom;
  final double paddingHorizontal;
  final double borderRadius;
  final bool autoScroll;
  final int intervalSeconds;
  final double dividerHeight;
  final bool showDividerLine;
  final List<int> rowPattern;
  final String? icon;
  final String? badgeText;
  final String? priceText;
  final String? ctaLabel;
  final Map<String, dynamic> raw;

  const HomeSectionConfig({
    this.cardStyle = 'standard',
    this.cardSize = 'compact',
    this.columns = 2,
    this.limit = 10,
    this.cardWidth,
    this.showHeader = true,
    this.showViewAll = true,
    this.viewAllLabel = 'See all',
    this.showRanking = true,
    this.showDiscount = true,
    this.editorialLabel,
    this.bgColor,
    this.bgColorEnd,
    this.accentColor,
    this.textColor,
    this.aspectRatio = 2.0,
    this.paddingTop = defaultPaddingVertical,
    this.paddingBottom = defaultPaddingVertical,
    this.paddingHorizontal = 16,
    this.borderRadius = 16,
    this.autoScroll = true,
    this.intervalSeconds = 5,
    this.dividerHeight = 16,
    this.showDividerLine = false,
    this.rowPattern = const [],
    this.icon,
    this.badgeText,
    this.priceText,
    this.ctaLabel,
    this.raw = const {},
  });

  /// The look this section was given in the admin panel, or null to keep the
  /// one it has always had. Null from an older server.
  String? get displayStyle => _asStr(raw['display_style']);

  /// Half the gap between two sections, when the layout does not say.
  ///
  /// Each section pads itself top and bottom, so two adjacent sections put
  /// twice this between them: 12 gives the 24dp the design system asks for.
  /// It used to be 8, which made the live server-driven home page sit on a
  /// 16dp rhythm while the fallback layout — which uses `IconSpace.section`
  /// directly — sat on 24. The same page had two rhythms depending on which
  /// endpoint had answered.
  ///
  /// A section that *does* carry a padding keeps it. Admin layouts are not
  /// overridden here; this is only what applies when nothing was set.
  static const defaultPaddingVertical = 12.0;

  factory HomeSectionConfig.fromJson(Object? rawValue) {
    final map = _asMap(rawValue);
    final pad = _asMap(map['padding']);
    final rawPattern = map['row_pattern'];
    final pattern = <int>[
      if (rawPattern is List)
        for (final item in rawPattern)
          if (_asInt(item, 0) > 0) _asInt(item, 0),
    ];

    return HomeSectionConfig(
      cardStyle: _asStr(map['card_style']) ?? 'standard',
      cardSize: _asStr(map['card_size']) ?? 'compact',
      columns: _asInt(map['columns'], 2).clamp(1, 6),
      limit: _asInt(map['limit'], 10).clamp(1, 50),
      cardWidth: _asNullableDouble(map['card_width']),
      showHeader: _asBool(map['show_header'], true),
      showViewAll: _asBool(map['show_view_all'], true),
      viewAllLabel: _asStr(map['view_all_label']) ?? 'See all',
      showRanking: _asBool(map['show_ranking'], true),
      showDiscount: _asBool(map['show_discount'], true),
      editorialLabel: _asStr(map['editorial_label']),
      bgColor: _asStr(map['bg_color']),
      bgColorEnd: _asStr(map['bg_color_end']),
      accentColor: _asStr(map['accent_color']),
      textColor: _asStr(map['text_color']),
      aspectRatio: _asDouble(map['aspect_ratio'], 2.0).clamp(0.2, 12.0),
      paddingTop: _asDouble(
        pad['top'] ?? map['padding_top'],
        defaultPaddingVertical,
      ).clamp(0, 64),
      paddingBottom: _asDouble(
        pad['bottom'] ?? map['padding_bottom'],
        defaultPaddingVertical,
      ).clamp(0, 64),
      paddingHorizontal: _asDouble(
        pad['horizontal'] ?? map['padding_horizontal'],
        16,
      ).clamp(0, 48),
      borderRadius: _asDouble(map['border_radius'], 16).clamp(0, 32),
      autoScroll: _asBool(map['auto_scroll'], true),
      intervalSeconds: _asInt(map['interval_seconds'], 5).clamp(2, 60),
      dividerHeight: _asDouble(map['divider_height'], 16).clamp(0, 120),
      showDividerLine: _asBool(map['show_divider_line'], false),
      rowPattern: pattern,
      icon: _asStr(map['icon']),
      badgeText: _asStr(map['badge_text']),
      priceText: _asStr(map['price_text']),
      ctaLabel: _asStr(map['cta_label']),
      raw: map,
    );
  }

  Map<String, dynamic> toJson() => {
    ...raw,
    'card_style': cardStyle,
    'card_size': cardSize,
    'columns': columns,
    'limit': limit,
    if (cardWidth != null) 'card_width': cardWidth,
    'show_header': showHeader,
    'show_view_all': showViewAll,
    'view_all_label': viewAllLabel,
    'show_ranking': showRanking,
    'show_discount': showDiscount,
    if (editorialLabel != null) 'editorial_label': editorialLabel,
    if (bgColor != null) 'bg_color': bgColor,
    if (bgColorEnd != null) 'bg_color_end': bgColorEnd,
    if (accentColor != null) 'accent_color': accentColor,
    if (textColor != null) 'text_color': textColor,
    'aspect_ratio': aspectRatio,
    'padding': {
      'top': paddingTop,
      'bottom': paddingBottom,
      'horizontal': paddingHorizontal,
    },
    'border_radius': borderRadius,
    'auto_scroll': autoScroll,
    'interval_seconds': intervalSeconds,
    'divider_height': dividerHeight,
    'show_divider_line': showDividerLine,
    if (rowPattern.isNotEmpty) 'row_pattern': rowPattern,
    if (icon != null) 'icon': icon,
    if (badgeText != null) 'badge_text': badgeText,
    if (priceText != null) 'price_text': priceText,
    if (ctaLabel != null) 'cta_label': ctaLabel,
  };
}

/// Drops products the home screen should not merchandise.
///
/// Two kinds get through from the catalogue and both look like a bug on a
/// storefront: a product with no photograph, which renders as a placeholder
/// in a grid of real phones, and the seed rows the team creates while setting
/// a campaign up ("test iphone", "Test Product 2"). Filtering here rather
/// than in each section means every carousel, grid and rail agrees.
///
/// This hides rows; it does not change them. A product with a photo and a
/// real name is always kept.
List<Map<String, dynamic>> _listable(List<Map<String, dynamic>> products) {
  bool keep(Map<String, dynamic> p) {
    final image = '${p['image'] ?? p['image_url'] ?? ''}'.trim();
    if (image.isEmpty || image == 'null' || image == 'false') return false;
    // Whole word only: "Testing Labs X1" is a seed row, "Contest" is not.
    return !RegExp(
      r'\btests?\b|\btesting\b|\bdummy\b|\bsample\b',
      caseSensitive: false,
    ).hasMatch('${p['name'] ?? ''}');
  }

  return [
    for (final p in products)
      if (keep(p)) p,
  ];
}

/// Which phone conditions each Store home tab is allowed to show.
///
/// The server scopes the layout it sends (see `LAYOUT_PHONE_TYPES` in
/// `home_constants.py`), and this is the same rule held on the phone: a layout
/// cached by an older build, or sent by a server that has not been updated
/// yet, still cannot put refurbished stock under Brand New.
///
/// The two tabs are the whole Store, and the catalogue holds exactly two
/// conditions, so between them nothing is unreachable.
const Map<String, List<String>> kLayoutPhoneTypes = {
  'store_home': ['new'],
  'store_home_renewed': ['refurbished'],
};

/// The phone type of a product payload, or null when it did not say.
String? _phoneTypeOf(Map<String, dynamic> map) {
  final raw = _asStr(map['phone_type']);
  return raw?.toLowerCase();
}

/// Whether a product belongs on a tab scoped to [types].
///
/// A payload that carries no `phone_type` is kept: an older server that does
/// not send the field would otherwise empty the page.
bool _inScope(Map<String, dynamic> map, Set<String> types) {
  if (types.isEmpty) return true;
  final type = _phoneTypeOf(map);
  return type == null || types.contains(type);
}

class HomeSectionModel {
  final int id;
  final String type;
  final int sequence;
  final String? title;
  final String? subtitle;
  final int? collectionId;
  final int totalProducts;
  final String? imageUrl;
  final HomeCampaignModel? campaign;
  final NavActionModel action;
  final HomeSectionConfig config;
  final List<Map<String, dynamic>> items;
  final List<Map<String, dynamic>> products;

  const HomeSectionModel({
    required this.id,
    required this.type,
    required this.sequence,
    this.title,
    this.subtitle,
    this.collectionId,
    this.totalProducts = 0,
    this.imageUrl,
    this.campaign,
    this.action = const NavActionModel(),
    this.config = const HomeSectionConfig(),
    this.items = const [],
    this.products = const [],
  });

  factory HomeSectionModel.fromJson(Map<String, dynamic> map) {
    return HomeSectionModel(
      id: _asInt(map['id'], 0),
      type: _asStr(map['type']) ?? 'unknown',
      sequence: _asInt(map['sequence'], 10),
      title: _asStr(map['title']),
      subtitle: _asStr(map['subtitle']),
      collectionId: _asNullableInt(map['collection_id']),
      totalProducts: _asInt(map['total_products'], 0),
      imageUrl: _asStr(map['image_url']),
      campaign: map['campaign'] is Map
          ? HomeCampaignModel.fromJson(
              Map<String, dynamic>.from(map['campaign'] as Map),
            )
          : null,
      action: NavActionModel.fromJson(map['action']),
      config: HomeSectionConfig.fromJson(map['config']),
      items: _asMapList(map['items']),
      products: _listable(_asMapList(map['products'])),
    );
  }

  /// This section with everything outside [types] taken out.
  ///
  /// Covers the three ways a phone reaches the page: a product list, an item
  /// that carries a product (the featured offer), and a tile that points at a
  /// condition (Shop by Condition, a category tile scoped to one type).
  HomeSectionModel scopedTo(Set<String> types) {
    if (types.isEmpty) return this;

    final keptProducts = [
      for (final p in products)
        if (_inScope(p, types)) p,
    ];
    final keptItems = [
      for (final item in items)
        if (_inScope(item, types) &&
            (item['product'] is! Map ||
                _inScope(
                  Map<String, dynamic>.from(item['product'] as Map),
                  types,
                )))
          item,
    ];

    if (keptProducts.length == products.length &&
        keptItems.length == items.length) {
      return this;
    }

    return HomeSectionModel(
      id: id,
      type: type,
      sequence: sequence,
      title: title,
      subtitle: subtitle,
      collectionId: collectionId,
      // The count came from the unscoped catalogue; once rows are dropped the
      // only honest total is what is left.
      totalProducts: keptProducts.length,
      imageUrl: imageUrl,
      campaign: campaign,
      action: action,
      config: config,
      items: keptItems,
      products: keptProducts,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'sequence': sequence,
    if (title != null) 'title': title,
    if (subtitle != null) 'subtitle': subtitle,
    if (collectionId != null) 'collection_id': collectionId,
    'total_products': totalProducts,
    if (imageUrl != null) 'image_url': imageUrl,
    if (campaign != null) 'campaign': campaign!.toJson(),
    'action': action.toJson(),
    'config': config.toJson(),
    'items': items,
    'products': products,
  };
}

/// The look of the app's top section, chosen in Odoo under App Header.
///
/// A picture, two colours and a style, and nothing about the page itself: it
/// changes without the page being published again.
class AppHeaderModel {
  final int id;
  final String style;

  /// As they were sent. One that cannot be read gets the app's own colour where
  /// it is drawn.
  final String? topColor;
  final String? bottomColor;

  /// Of the names, those of the open tab and the chosen page, the icons, and the
  /// open tab's icon and the line. Null, as most headers have it, leaves them to
  /// the app.
  final String? textColor;
  final String? selectedTextColor;
  final String? iconColor;
  final String? highlightColor;
  final String? imageUrl;
  final String? animationUrl;

  /// When it stops, by the server's clock. Null for no end.
  final DateTime? dateEnd;

  const AppHeaderModel({
    required this.id,
    this.style = 'dark',
    this.topColor,
    this.bottomColor,
    this.textColor,
    this.selectedTextColor,
    this.iconColor,
    this.highlightColor,
    this.imageUrl,
    this.animationUrl,
    this.dateEnd,
  });

  bool get isLight => style == 'light';

  bool isActiveAt(DateTime utcNow) =>
      dateEnd == null || !utcNow.isAfter(dateEnd!);

  /// Reads a `header` as the server sent it. Null when there is none, and when
  /// what came is not a header at all; one bad value inside it only loses that
  /// value.
  static AppHeaderModel? tryParse(Object? raw) {
    if (raw is! Map) return null;
    try {
      final header = AppHeaderModel.fromJson(Map<String, dynamic>.from(raw));
      return header.id > 0 ? header : null;
    } catch (_) {
      return null;
    }
  }

  static String? _address(Object? value) {
    final s = _asStr(value);
    final uri = s == null ? null : Uri.tryParse(s);
    final web = uri != null && (uri.isScheme('http') || uri.isScheme('https'));
    return web && uri.host.isNotEmpty ? s : null;
  }

  factory AppHeaderModel.fromJson(Map<String, dynamic> map) {
    return AppHeaderModel(
      id: _asInt(map['id'], 0),
      style: _asStr(map['style']) ?? 'dark',
      topColor: _asStr(map['top_color']),
      bottomColor: _asStr(map['bottom_color']),
      textColor: _asStr(map['text_color']),
      iconColor: _asStr(map['icon_color']),
      selectedTextColor: _asStr(map['selected_text_color']),
      highlightColor: _asStr(map['highlight_color']),
      imageUrl: _address(map['image']),
      animationUrl: _address(map['animation']),
      dateEnd: _parseServerDateTime(_asStr(map['date_end'])),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'style': style,
    if (topColor != null) 'top_color': topColor,
    if (bottomColor != null) 'bottom_color': bottomColor,
    if (textColor != null) 'text_color': textColor,
    if (selectedTextColor != null) 'selected_text_color': selectedTextColor,
    if (iconColor != null) 'icon_color': iconColor,
    if (highlightColor != null) 'highlight_color': highlightColor,
    if (imageUrl != null) 'image': imageUrl,
    if (animationUrl != null) 'animation': animationUrl,
    if (dateEnd != null) 'date_end': dateEnd!.toIso8601String(),
  };
}

class HomeLayoutResponse {
  /// How long a page is good for, in seconds, when the server does not say.
  static const usualTtl = 300;

  final int schemaVersion;
  final int layoutVersion;

  /// Which header was sent, and when it was last changed. It moves on its own,
  /// without [layoutVersion]. Empty from an older server and with no header.
  final String headerRevision;

  /// Null for the app's own look.
  final AppHeaderModel? header;
  final String layoutKey;

  /// The phone conditions this layout may show, empty when it is not scoped.
  final List<String> phoneTypes;
  final String platform;
  final String minAppVersion;
  final DateTime? serverTime;
  final int cacheTtl;
  final DateTime fetchedAtUtc;
  final bool upgradeRecommended;
  final List<HomeSectionModel> sections;

  const HomeLayoutResponse({
    this.schemaVersion = 1,
    this.layoutVersion = 1,
    this.headerRevision = '',
    this.header,
    this.layoutKey = 'store_home',
    this.phoneTypes = const [],
    this.platform = 'all',
    this.minAppVersion = '1.0.0',
    this.serverTime,
    this.cacheTtl = 300,
    required this.fetchedAtUtc,
    this.upgradeRecommended = false,
    this.sections = const [],
  });

  bool isExpiredAt(DateTime utcNow) {
    if (cacheTtl <= 0) return true;
    return utcNow.difference(fetchedAtUtc).inSeconds >= cacheTtl;
  }

  /// Offset between server UTC clock and local device UTC clock so countdown
  /// timers stay accurate regardless of device clock skew.
  Duration get serverClockOffset {
    if (serverTime == null) return Duration.zero;
    return serverTime!.difference(fetchedAtUtc);
  }

  factory HomeLayoutResponse.fromJson(
    Map<String, dynamic> map, {
    DateTime? fetchedAtUtc,
  }) {
    final layoutKey = _asStr(map['layout_key']) ?? 'store_home';
    // The server's own scope when it sent one, and the rule held here when it
    // did not -- an app talking to an older backend still gets a clean tab.
    final rawTypes = map['phone_types'];
    final phoneTypes = <String>[
      if (rawTypes is List)
        for (final t in rawTypes)
          if (_asStr(t) != null) '$t'.trim().toLowerCase(),
    ];
    final scope =
        (phoneTypes.isNotEmpty
                ? phoneTypes
                : (kLayoutPhoneTypes[layoutKey] ?? const <String>[]))
            .toSet();

    final rawSections = _asMapList(map['sections']);
    final sections = <HomeSectionModel>[];
    for (final raw in rawSections) {
      final parsed = HomeSectionModel.fromJson(raw);
      final scoped = parsed.scopedTo(scope);
      // A section the scope emptied is dropped; one that never carried a
      // phone is left exactly as it was, so this cannot quietly change what
      // an unscoped page shows.
      if (identical(scoped, parsed) ||
          scoped.products.isNotEmpty ||
          scoped.items.isNotEmpty) {
        sections.add(scoped);
      }
    }
    sections.sort((a, b) => a.sequence.compareTo(b.sequence));

    final fetched =
        _parseServerDateTime(_asStr(map['fetched_at'])) ??
        fetchedAtUtc ??
        DateTime.now().toUtc();

    return HomeLayoutResponse(
      schemaVersion: _asInt(map['schema_version'], 1),
      layoutVersion: _asInt(map['layout_version'], 1),
      headerRevision: _asStr(map['header_revision']) ?? '',
      header: AppHeaderModel.tryParse(map['header']),
      layoutKey: layoutKey,
      phoneTypes: scope.toList(),
      platform: _asStr(map['platform']) ?? 'all',
      minAppVersion: _asStr(map['min_app_version']) ?? '1.0.0',
      serverTime: _parseServerDateTime(_asStr(map['server_time'])),
      cacheTtl: _asInt(map['cache_ttl'], 300),
      fetchedAtUtc: fetched,
      upgradeRecommended: _asBool(map['upgrade_recommended'], false),
      sections: sections,
    );
  }

  Map<String, dynamic> toJson() => {
    'schema_version': schemaVersion,
    'layout_version': layoutVersion,
    if (headerRevision.isNotEmpty) 'header_revision': headerRevision,
    if (header != null) 'header': header!.toJson(),
    'layout_key': layoutKey,
    if (phoneTypes.isNotEmpty) 'phone_types': phoneTypes,
    'platform': platform,
    'min_app_version': minAppVersion,
    if (serverTime != null) 'server_time': serverTime!.toIso8601String(),
    'cache_ttl': cacheTtl,
    'fetched_at': fetchedAtUtc.toIso8601String(),
    'upgrade_recommended': upgradeRecommended,
    'sections': [for (final s in sections) s.toJson()],
  };

  String encode() => jsonEncode(toJson());

  static HomeLayoutResponse? tryDecode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final resp = HomeLayoutResponse.fromJson(
        Map<String, dynamic>.from(decoded),
      );
      if (resp.sections.isEmpty) return null;
      return resp;
    } catch (_) {
      return null;
    }
  }
}
