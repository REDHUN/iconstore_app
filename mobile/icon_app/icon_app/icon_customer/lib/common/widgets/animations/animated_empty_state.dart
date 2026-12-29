import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/api.dart';
import '../../../screens/shell/widgets/light_empty.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/drawing.dart';
import '../../../ui/components/picture_over_words.dart';

/// Every empty or error situation the app can show, each with its own picture
/// and default copy. Callers override the copy when the screen knows something
/// more specific (a search term, a city, a filter).
enum EmptyStateKind {
  favourites,
  search,
  messages,
  orders,
  listings,
  notifications,
  noNearby,
  noInternet,
  serverError;

  /// The picture of this kind.
  StatePicture get picture => _specs[this]!.picture;

  bool get isError => this == noInternet || this == serverError;
}

/// What a button of these pages does. A page that answers later returns its
/// future, and the button waits for it.
typedef StateAction = FutureOr<void> Function();

class _StateSpec {
  final StatePicture picture;
  final String title;
  final String message;
  final String action;

  const _StateSpec(this.picture, this.title, this.message, this.action);
}

const _tryAgain = 'Try again';
const _trying = 'Trying...';

const _specs = <EmptyStateKind, _StateSpec>{
  EmptyStateKind.favourites: _StateSpec(
    AppStates.heart,
    'No favourites yet',
    'Tap the heart on any phone to keep it here for later.',
    'Find phones',
  ),
  EmptyStateKind.search: _StateSpec(
    AppStates.search,
    'No matches',
    'Nothing matched that search. Try a different model or clear your filters.',
    'Clear filters',
  ),
  EmptyStateKind.messages: _StateSpec(
    AppStates.messages,
    'No messages',
    'When you contact a seller or our team, the conversation shows up here.',
    'Browse listings',
  ),
  EmptyStateKind.orders: _StateSpec(
    AppStates.parcel,
    'No orders yet',
    'Your purchases, repairs and their delivery status will appear here.',
    'Start shopping',
  ),
  EmptyStateKind.listings: _StateSpec(
    AppStates.tag,
    'No listings yet',
    'List the phone you are not using and reach buyers near you.',
    'Post a listing',
  ),
  EmptyStateKind.notifications: _StateSpec(
    AppStates.bell,
    'Nothing new',
    'Order updates, price drops and repair progress will land here.',
    'Back to store',
  ),
  EmptyStateKind.noNearby: _StateSpec(
    AppStates.place,
    'Nothing nearby',
    'No listings within range yet. Widen the distance to see more.',
    'Widen search',
  ),
  // The phone may well have internet: the server did not answer, that is all
  // the app knows.
  EmptyStateKind.noInternet: _StateSpec(
    AppStates.offline,
    'No connection',
    'Check your internet connection and try again. Nothing was lost.',
    _tryAgain,
  ),
  EmptyStateKind.serverError: _StateSpec(
    AppStates.wrong,
    'Something went wrong',
    ApiException.ourFault,
    _tryAgain,
  ),
};

/// ─────────────────────────────────────────────────────────────────────────────
/// An empty or error page: a picture in a round light, what is the matter, and
/// one clear way forward. It is the empty cart's look, see [LightEmptyBody], in
/// the middle of the room there is.
///
/// Nothing in it moves. The name is from the drawings it had before.
/// ─────────────────────────────────────────────────────────────────────────────
class AnimatedEmptyState extends StatefulWidget {
  final EmptyStateKind kind;
  final String? title;

  /// Empty where the title says it all.
  final String? message;
  final String? actionLabel;

  /// The button is only there while this is. It is not called again before what
  /// it started has ended.
  final StateAction? onAction;

  /// Smaller, for use inside a card or a sheet.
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
  State<AnimatedEmptyState> createState() => _AnimatedEmptyStateState();
}

class _AnimatedEmptyStateState extends State<AnimatedEmptyState> {
  /// Between a tap and its answer.
  bool _busy = false;

  void _act() {
    if (_busy) return;
    final answer = widget.onAction!();
    setState(() => _busy = true);
    if (answer is Future<void>) {
      answer.whenComplete(_done);
    } else {
      // It has done all it does. A second tap of a double one comes before the
      // page has changed.
      WidgetsBinding.instance.addPostFrameCallback((_) => _done());
    }
  }

  void _done() {
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final spec = _specs[kind]!;
    final compact = widget.compact;
    final scale = spec.picture.scale(compact: compact);
    final message = widget.message ?? spec.message;

    // Beside the camera of a phone on its side, and over the line at its foot.
    final inset = compact ? EdgeInsets.zero : MediaQuery.paddingOf(context);
    final sides = EdgeInsets.only(
      left: AppStates.side + inset.left,
      right: AppStates.side + inset.right,
    );
    final waiting = _busy && kind.isError;

    return PictureOverWords(
      size: spec.picture.size * scale,
      least: AppStates.lightLeast / (spec.picture.light * scale),
      sides: sides,
      top: AppStates.pad,
      // The words bring the room over them, for when they stand alone.
      gap: AppStates.titleTop - AppStates.pad,
      picture: FittedBox(
        child: _Picture(picture: spec.picture, scale: scale),
      ),
      words: SingleChildScrollView(
        primary: false,
        padding: sides.copyWith(
          top: AppStates.pad,
          bottom: AppStates.pad + inset.bottom,
        ),
        child: LightWords(
          title: widget.title ?? spec.title,
          line: message.isEmpty ? null : message,
          action: waiting ? _trying : widget.actionLabel ?? spec.action,
          onAction: widget.onAction == null ? null : _act,
          waiting: waiting,
          buttonTop: AppStates.buttonTop,
          asOne: true,
          announce: kind.isError,
        ),
      ),
    );
  }
}

/// A thing in the middle of its light, or the boy on the foot of his.
class _Picture extends StatelessWidget {
  final StatePicture picture;
  final double scale;

  const _Picture({required this.picture, required this.scale});

  @override
  Widget build(BuildContext context) {
    final light = RoundLight(size: picture.light * scale);
    final drawing = Drawing(picture.asset, height: picture.height * scale);
    if (!picture.stands) {
      return Stack(alignment: Alignment.center, children: [light, drawing]);
    }
    final foot = AppStates.boyFoot * scale;
    final shadow = AppStates.shadow * scale;
    return SizedBox.fromSize(
      size: picture.size * scale,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          Positioned(bottom: foot, child: light),
          Positioned(
            bottom: foot - shadow.height / 2,
            child: Container(
              width: shadow.width,
              height: shadow.height,
              decoration: BoxDecoration(
                borderRadius: AppStates.shadowR * scale,
                boxShadow: AppStates.shadowOf(context.market, scale),
              ),
            ),
          ),
          Positioned(bottom: foot - picture.under * scale, child: drawing),
        ],
      ),
    );
  }
}

/// The two failures, which share everything but their picture and words.
class AnimatedErrorView extends StatelessWidget {
  final bool offline;
  final String? message;
  final StateAction? onRetry;

  /// Smaller, for a failure shown inside a card or a sheet rather than on a
  /// whole page.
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
