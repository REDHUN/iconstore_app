import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../theme/theme.dart';
import 'animated_button.dart';
import 'animated_illustration.dart';

/// Every empty or error situation the app can show, each with its own
/// illustration and default copy. Callers override the copy when the screen
/// knows something more specific (a search term, a city, a filter).
enum EmptyStateKind {
  cart,
  favourites,
  search,
  messages,
  orders,
  listings,
  notifications,
  noInternet,
  serverError,
  noLocation,
  noNearby,
  outOfStock,
}

const _empty = 'assets/illustrations/empty_states';
const _error = 'assets/illustrations/error';
const _props = 'assets/illustrations/props';

class _StateSpec {
  final String asset;
  final String title;
  final String message;
  final String action;

  const _StateSpec(this.asset, this.title, this.message, this.action);
}

const _specs = <EmptyStateKind, _StateSpec>{
  EmptyStateKind.cart: _StateSpec(
    '$_empty/empty_cart.svg',
    'Your cart is empty',
    'Browse certified refurbished phones and add one to your cart.',
    'Shop phones',
  ),
  EmptyStateKind.favourites: _StateSpec(
    '$_empty/empty_favourites.svg',
    'No favourites yet',
    'Tap the heart on any phone to keep it here for later.',
    'Find phones',
  ),
  EmptyStateKind.search: _StateSpec(
    '$_empty/empty_search.svg',
    'No matches',
    'Nothing matched that search. Try a different model or clear your filters.',
    'Clear filters',
  ),
  EmptyStateKind.messages: _StateSpec(
    '$_empty/empty_messages.svg',
    'No messages',
    'When you contact a seller or our team, the conversation shows up here.',
    'Browse listings',
  ),
  EmptyStateKind.orders: _StateSpec(
    '$_empty/empty_orders.svg',
    'No orders yet',
    'Your purchases, repairs and their delivery status will appear here.',
    'Start shopping',
  ),
  EmptyStateKind.listings: _StateSpec(
    '$_empty/empty_listings.svg',
    'No listings yet',
    'List the phone you are not using and reach buyers near you.',
    'Post a listing',
  ),
  EmptyStateKind.notifications: _StateSpec(
    '$_empty/empty_notifications.svg',
    'Nothing new',
    'Order updates, price drops and repair progress will land here.',
    'Back to store',
  ),
  EmptyStateKind.noInternet: _StateSpec(
    '$_error/no_internet.svg',
    'You are offline',
    'Check your connection and try again. Nothing was lost.',
    'Retry',
  ),
  EmptyStateKind.serverError: _StateSpec(
    '$_error/server_error.svg',
    'Something went wrong',
    'Our end had a problem. Give it another try in a moment.',
    'Try again',
  ),
  EmptyStateKind.noLocation: _StateSpec(
    '$_error/no_location.svg',
    'Location unavailable',
    'Turn on location, or pick your city, to see what is close by.',
    'Choose city',
  ),
  EmptyStateKind.noNearby: _StateSpec(
    '$_error/no_nearby.svg',
    'Nothing nearby',
    'No listings within range yet. Widen the distance to see more.',
    'Widen search',
  ),
  EmptyStateKind.outOfStock: _StateSpec(
    '$_empty/empty_orders.svg',
    'Out of stock',
    'This one has sold out. We can show you the closest phones we do have.',
    'See similar phones',
  ),
};

/// An empty or error state: looping illustration, heading, explanation and one
/// clear way forward.
///
/// The illustration breathes rather than performs — an empty state is already
/// a small disappointment, and a bouncing character makes it worse.
class AnimatedEmptyState extends StatelessWidget {
  final EmptyStateKind kind;
  final String? title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Shrinks the illustration for use inside a card or a sheet.
  final bool compact;

  const AnimatedEmptyState({
    super.key,
    required this.kind,
    this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final spec = _specs[kind]!;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: 32,
          vertical: compact ? 16 : 32,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: compact ? 180 : 250,
              child: AnimatedIllustration(
                aspectRatio: 1.08,
                layers: [
                  IllustrationLayer(
                    spec.asset,
                    center: const Offset(0.5, 0.5),
                    widthFactor: 0.95,
                    entrance: LayerEntrance.rise,
                    loop: LayerLoop.float,
                    amplitude: 0.014,
                  ),
                  const IllustrationLayer(
                    '$_props/prop_spark_lime.svg',
                    center: Offset(0.84, 0.2),
                    widthFactor: 0.1,
                    entrance: LayerEntrance.scale,
                    loop: LayerLoop.drift,
                    delay: 0.5,
                    amplitude: 0.02,
                  ),
                ],
              ),
            ),
            SizedBox(height: compact ? 14 : 24),
            Text(
              title ?? spec.title,
              textAlign: TextAlign.center,
              style: context.iconType.section.copyWith(fontSize: 19),
            ),
            // An empty message is a title that says it all, and leaves no gap.
            if (message != '') ...[
              const SizedBox(height: 8),
              Text(
                message ?? spec.message,
                textAlign: TextAlign.center,
                style: context.iconType.body.copyWith(
                  height: 1.5,
                  color: context.colors.textSecondary,
                ),
              ),
            ],
            if (onAction != null) ...[
              const SizedBox(height: 22),
              BrandButton(
                label: actionLabel ?? spec.action,
                onPressed: onAction,
                expand: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Convenience wrapper for the two connectivity/server failures, which share
/// everything but their illustration.
class AnimatedErrorView extends StatelessWidget {
  final bool offline;
  final String? message;
  final VoidCallback? onRetry;

  /// Shrinks the illustration, for a failure shown inside a tab body, a card
  /// or a sheet rather than on a whole screen.
  final bool compact;

  const AnimatedErrorView({
    super.key,
    this.offline = false,
    this.message,
    this.onRetry,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) => AnimatedEmptyState(
    kind: offline ? EmptyStateKind.noInternet : EmptyStateKind.serverError,
    message: message,
    onAction: onRetry,
    compact: compact,
  );
}
