import 'package:flutter/material.dart';

/// What a piece of news is about, as Odoo names it.
typedef NewsSubject = ({String? model, int? id});

abstract final class NewsModel {
  static const order = 'sale.order';
  static const repair = 'icon.repair.booking';
  static const sellRequest = 'icon.buyback.order';
  static const chat = 'icon.marketplace.thread';
  static const ad = 'icon.marketplace.listing';
  static const phone = 'product.template';
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A page that shows one thing of the shop, and loads it again when there is
/// news about it.
/// ─────────────────────────────────────────────────────────────────────────────
class LivePage extends StatefulWidget {
  final String model;

  /// Null while it is not known yet, as of a chat that is being opened.
  final int? Function(BuildContext context) id;

  /// Quietly: what is on the page stays until the new data is there, and a
  /// failure changes nothing.
  final void Function(BuildContext context) refresh;
  final Widget child;

  const LivePage({
    super.key,
    required this.model,
    required this.id,
    required this.refresh,
    required this.child,
  });

  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage> {
  static final _open = <_LivePageState>{};

  ModalRoute<Object?>? _route;

  bool _shows(NewsSubject about) =>
      about.id != null &&
      about.model == widget.model &&
      about.id == widget.id(context);

  @override
  void initState() {
    super.initState();
    _open.add(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  @override
  void dispose() {
    _open.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Which pages of the app's navigator are open, and which one is on top. A sheet
/// or a dialog over a page does not count: the page is still the one in view.
class OpenPages extends NavigatorObserver {
  final _pages = <Route<Object?>>[];

  bool isOnTop(NewsSubject about) =>
      _pages.isNotEmpty &&
      _LivePageState._open.any(
        (p) => p._route == _pages.last && p._shows(about),
      );

  /// Loads every open page of [about] again, also those under another page.
  void refresh(NewsSubject about) {
    for (final page in [..._LivePageState._open]) {
      if (page._shows(about)) page.widget.refresh(page.context);
    }
  }

  @override
  void didPush(Route<Object?> route, Route<Object?>? previousRoute) {
    if (route is PageRoute) _pages.add(route);
  }

  @override
  void didPop(Route<Object?> route, Route<Object?>? previousRoute) =>
      _pages.remove(route);

  @override
  void didRemove(Route<Object?> route, Route<Object?>? previousRoute) =>
      _pages.remove(route);

  @override
  void didReplace({Route<Object?>? newRoute, Route<Object?>? oldRoute}) {
    final at = oldRoute == null ? -1 : _pages.indexOf(oldRoute);
    if (at >= 0) _pages.removeAt(at);
    if (newRoute is PageRoute) {
      _pages.insert(at < 0 ? _pages.length : at, newRoute);
    }
  }
}
