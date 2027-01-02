import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../theme/theme.dart';
import 'app_glyph.dart';
import 'app_pressable.dart';

/// What a small message says, and so the icon and the colour of its tile.
enum MessageKind {
  done(AppGlyph.check),
  problem(AppGlyph.alert),
  removed(AppGlyph.trash),
  note(AppGlyph.info),

  /// From the shop. Its icon goes by what it is about.
  news(AppGlyph.bell);

  const MessageKind(this.glyph);

  final AppGlyph glyph;
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A small message at the foot of the page. Every one in the app comes through
/// here.
///
/// A function rather than a widget, because a message has no place in a tree: it
/// is a thing that happens. It goes through [ScaffoldMessenger], so it stays
/// when the page changes and sits above the bottom bar. It takes the place of
/// the message that is there; for news see [afterUndo].
///
/// [onUndo] and [onView] are its button, and one message has one at most.
/// Nothing that only this button can do belongs here: the message goes by
/// itself.
/// ─────────────────────────────────────────────────────────────────────────────
void showAppMessage(
  ScaffoldMessengerState messenger, {
  required MessageKind kind,
  required String text,
  String title = '',

  /// In place of the icon of [kind].
  AppGlyph? icon,
  VoidCallback? onUndo,
  VoidCallback? onView,
}) {
  assert(onUndo == null || onView == null);
  final board = _boardOf(messenger);
  final message = _Message(
    board: board,
    messenger: messenger,
    kind: kind,
    icon: icon ?? kind.glyph,
    title: text.isEmpty ? '' : title,
    text: text.isEmpty ? title : text,
    onUndo: onUndo,
    onView: onView,
  );
  board.current = message;
  messenger.clearSnackBars();
  messenger
      .showSnackBar(
        _MessageBar(
          message,
          // A screen reader may need longer to get to the button.
          persist:
              message.act != null &&
              MediaQuery.accessibleNavigationOf(messenger.context),
        ),
      )
      .closed
      .then((_) => board.gone(message));
}

/// Runs [show], which shows a piece of news, as soon as no message with "Undo"
/// is in the way. Of several that wait only the last one is shown.
void afterUndo(ScaffoldMessengerState messenger, VoidCallback show) {
  final board = _boardOf(messenger);
  if (board.current?.onUndo != null) {
    board.waiting = show;
    return;
  }
  board.waiting = null;
  show();
}

/// A message about something that was done, unless [kind] says otherwise.
void showAppToast(
  BuildContext context,
  String message, {
  MessageKind kind = MessageKind.done,
}) => showAppMessage(ScaffoldMessenger.of(context), kind: kind, text: message);

/// What is on show, and the news that waits for it.
class _Board {
  _Message? current;
  VoidCallback? waiting;

  void gone(_Message message) {
    // Another one took its place.
    if (current != message) return;
    current = null;
    final next = waiting;
    waiting = null;
    next?.call();
  }
}

final _boards = Expando<_Board>();
_Board _boardOf(ScaffoldMessengerState messenger) =>
    _boards[messenger] ??= _Board();

class _Message {
  final _Board board;
  final ScaffoldMessengerState messenger;
  final MessageKind kind;
  final AppGlyph icon;
  final String title;
  final String text;
  final VoidCallback? onUndo;
  final VoidCallback? onView;

  _Message({
    required this.board,
    required this.messenger,
    required this.kind,
    required this.icon,
    required this.title,
    required this.text,
    required this.onUndo,
    required this.onView,
  });

  /// When its card had come in. Every page that is open draws the card, and one
  /// that opens later goes on with the same time.
  Duration? since;
  bool _used = false;

  VoidCallback? get act => onUndo ?? onView;
  String get label => onUndo != null ? 'Undo' : 'View';
  Duration get stays => onUndo != null
      ? AppMessage.undoStays
      : onView != null
      ? AppMessage.viewStays
      : AppMessage.stays;

  /// Once: a second tap would put the phone back twice.
  void use() {
    if (_used) return;
    _used = true;
    if (board.current == this) {
      messenger.hideCurrentSnackBar(reason: SnackBarClosedReason.action);
    }
    act!();
  }
}

/// The [SnackBar] round the card, which is clear. Its own way of coming in is
/// left out: the card has another.
class _MessageBar extends SnackBar {
  final _Message message;

  _MessageBar(this.message, {required bool super.persist})
    : super(content: const SizedBox.shrink(), duration: message.stays);

  @override
  SnackBar withAnimation(Animation<double> newAnimation, {Key? fallbackKey}) =>
      SnackBar(
        key: fallbackKey,
        animation: kAlwaysCompleteAnimation,
        content: _MessageCard(message, newAnimation),
        duration: duration,
        persist: persist,
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppPalette.transparent,
        elevation: 0,
        margin: AppMessage.margin,
        padding: EdgeInsets.zero,
        shape: const _CardShape(),
        clipBehavior: Clip.none,
      );
}

/// Where the card is in the room it has, so that the page can be tapped beside
/// it on a wide screen.
class _CardShape extends ShapeBorder {
  const _CardShape();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(
        AppMessage.cardR.toRRect(
          Rect.fromCenter(
            center: rect.center,
            width: math.min(rect.width, AppMessage.mostWide),
            height: rect.height,
          ),
        ),
      );

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

class _MessageCard extends StatefulWidget {
  final _Message message;

  /// The coming and going of the message.
  final Animation<double> arrival;

  const _MessageCard(this.message, this.arrival);

  @override
  State<_MessageCard> createState() => _MessageCardState();
}

class _MessageCardState extends State<_MessageCard>
    with TickerProviderStateMixin {
  late final CurvedAnimation _shown;

  /// How much of the time for "Undo" is gone. Only with a line.
  AnimationController? _time;
  final _scroll = ScrollController();

  _Message get _message => widget.message;

  @override
  void initState() {
    super.initState();
    _shown = CurvedAnimation(
      parent: widget.arrival,
      curve: AppMotion.curve,
      reverseCurve: AppMotion.curveMove,
    );
    widget.arrival.addStatusListener(_onArrival);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final hasLine =
        _message.onUndo != null &&
        !context.reducedMotion &&
        !MediaQuery.accessibleNavigationOf(context);
    if (hasLine == (_time != null)) return;
    _time?.dispose();
    _time = hasLine
        ? AnimationController(vsync: this, duration: _message.stays)
        : null;
    _onArrival(widget.arrival.status);
  }

  /// The time starts when the card has come in, as that of the message does.
  void _onArrival(AnimationStatus status) {
    final time = _time;
    if (!status.isCompleted || time == null) return;
    final now = SchedulerBinding.instance.currentFrameTimeStamp;
    final gone = now - (_message.since ??= now);
    time.forward(
      from: (gone.inMicroseconds / _message.stays.inMicroseconds).clamp(0, 1),
    );
  }

  @override
  void dispose() {
    widget.arrival.removeStatusListener(_onArrival);
    _shown.dispose();
    _time?.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = Align(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppMessage.mostWide),
        child: AppMessage.isShort(MediaQuery.sizeOf(context).height)
            ? MediaQuery.withClampedTextScaling(
                maxScaleFactor: AppMessage.mostTextShort,
                child: Builder(builder: _card),
              )
            : _card(context),
      ),
    );
    if (context.reducedMotion) return card;
    return FadeTransition(
      opacity: _shown,
      child: AnimatedBuilder(
        animation: _shown,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, AppMessage.rise * (1 - _shown.value)),
          child: child,
        ),
        child: card,
      ),
    );
  }

  Widget _card(BuildContext context) {
    final media = MediaQuery.of(context);
    final time = _time;
    final room = time != null ? AppMessage.lineRoom : 0.0;
    final least = AppMessage.least + room;
    final card = Container(
      constraints: BoxConstraints(
        minHeight: least,
        maxHeight: math.max(
          least,
          (media.size.height - media.viewInsets.bottom) *
              (AppMessage.isShort(media.size.height)
                  ? AppMessage.mostShareShort
                  : AppMessage.mostShare),
        ),
      ),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppMessage.cardR,
        boxShadow: AppMessage.shadow(context.text),
      ),
      child: Stack(
        // Gives the row at least the height of the card, for its middle.
        fit: StackFit.passthrough,
        children: [
          Padding(
            // At the right the words or the button have it.
            padding: const EdgeInsets.all(
              AppMessage.pad,
            ).copyWith(right: 0, bottom: AppMessage.pad + room),
            child: LayoutBuilder(
              builder: (context, box) => _row(
                context,
                beside: AppMessage.buttonBeside(
                  box.maxWidth - AppMessage.pad,
                  media.textScaler,
                ),
              ),
            ),
          ),
          if (time != null)
            Positioned(
              left: AppMessage.lineSide,
              right: AppMessage.lineSide,
              bottom: AppMessage.lineFoot,
              child: MessageTimeLine(time),
            ),
        ],
      ),
    );
    if (_message.onView == null) return card;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // A screen reader has the button for it.
      excludeFromSemantics: true,
      onTap: _message.use,
      child: card,
    );
  }

  Widget _row(BuildContext context, {required bool beside}) {
    final button = _message.act == null ? null : _button(context);
    // The bar of a text that scrolls is in the gap beside it.
    final words = Scrollbar(
      controller: _scroll,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.only(right: AppMessage.gap),
        child: _words(context),
      ),
    );
    return Row(
      children: [
        _tile(context),
        const SizedBox(width: AppMessage.gap),
        Expanded(
          child: button == null || beside
              ? words
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(child: words),
                    const SizedBox(height: AppMessage.buttonUnder),
                    button,
                  ],
                ),
        ),
        if (button != null && beside) ...[
          button,
          const SizedBox(width: AppMessage.pad),
        ],
      ],
    );
  }

  Widget _tile(BuildContext context) {
    final colors = context.colors;
    final market = context.market;
    final (ground, ink) = switch (_message.kind) {
      MessageKind.done => (colors.success, colors.wordsOn(colors.success)),
      MessageKind.problem => (colors.danger, colors.wordsOn(colors.danger)),
      _ => (market.fill, market.onFill),
    };
    return Container(
      width: AppMessage.tile,
      height: AppMessage.tile,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: ground, borderRadius: AppMessage.tileR),
      child: AppIcon(_message.icon, size: AppMessage.icon, color: ink),
    );
  }

  Widget _words(BuildContext context) {
    final text = context.text;
    final lines = _message.kind == MessageKind.news
        ? AppMessage.newsLines
        : null;
    final overflow = lines == null ? null : TextOverflow.ellipsis;
    final alone = _message.title.isEmpty;
    final words = Text(
      _message.text,
      maxLines: lines,
      overflow: overflow,
      style: alone ? AppMessage.alone(text) : AppMessage.text(text),
    );
    if (alone) return words;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _message.title,
          maxLines: lines,
          overflow: overflow,
          style: AppMessage.title(text),
        ),
        const SizedBox(height: AppMessage.titleGap),
        words,
      ],
    );
  }

  Widget _button(BuildContext context) => AppPressable(
    onTap: _message.use,
    semanticLabel: _message.label,
    enforceMinTap: false,
    child: Container(
      constraints: const BoxConstraints(
        minWidth: AppMessage.buttonLeast,
        minHeight: AppMessage.button,
      ),
      padding: AppMessage.buttonPad,
      decoration: BoxDecoration(
        color: AppMessage.buttonGround(context.colors),
        borderRadius: AppMessage.buttonR,
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          _message.label,
          maxLines: 1,
          style: AppMessage.buttonWords(context.text, context.colors),
        ),
      ),
    ),
  );
}

/// How long "Undo" is still there: full when [gone] is 0, empty when it is 1.
class MessageTimeLine extends StatelessWidget {
  final Animation<double> gone;

  const MessageTimeLine(this.gone, {super.key});

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ClipRRect(
      borderRadius: AppMessage.lineR,
      child: ColoredBox(
        color: AppMessage.lineGround(context.colors),
        child: SizedBox(
          height: AppMessage.line,
          child: AnimatedBuilder(
            animation: gone,
            builder: (_, bar) => FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: 1 - gone.value,
              child: bar,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppMessage.lineColor(context.colors),
                borderRadius: AppMessage.lineR,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A bottom sheet, over a scrim, rounded at the top.
///
/// Every sheet in the app comes through here so they all slide at the same
/// speed and sit on the same scrim — the filter sheet, the Renewed explainer,
/// the sort options. It is capped at 90% of the screen and scrolls inside that,
/// because a sheet that fills the screen is a page and should have been pushed
/// as one.
/// ─────────────────────────────────────────────────────────────────────────────
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,

  /// Lets the sheet be dragged to full height, for a filter sheet with many
  /// groups in it.
  bool expand = false,

  /// False for a sheet that must be answered rather than dismissed.
  bool dismissible = true,

  /// For a sheet over a page whose own panel is rounder.
  BorderRadius radius = AppRadius.sheetR,

  /// In place of the ordinary grip, for the look of another part of the app.
  Widget? handle,
}) {
  final colors = context.colors;

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    isDismissible: dismissible,
    enableDrag: dismissible,
    backgroundColor: colors.surface,
    barrierColor: colors.scrim,
    elevation: 0,
    useSafeArea: true,
    // [_SheetFrame] draws the handle; the theme's would be a second one.
    showDragHandle: false,
    shape: RoundedRectangleBorder(borderRadius: radius),
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * (expand ? 0.92 : 0.9),
    ),
    builder: (context) => _SheetFrame(
      handle: handle,
      child: Builder(builder: builder),
    ),
  );
}

/// The handle and the padding every sheet shares, so no sheet has to remember
/// to leave room for the keyboard or the home indicator.
class _SheetFrame extends StatelessWidget {
  final Widget child;
  final Widget? handle;
  const _SheetFrame({required this.child, this.handle});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          handle ??
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                child: Container(
                  height: 4,
                  width: 36,
                  decoration: BoxDecoration(
                    color: colors.borderStrong,
                    borderRadius: AppRadius.chipR,
                  ),
                ),
              ),
          Flexible(child: child),
        ],
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A sheet's own header: a title, an optional count of what is active, and a
/// "Clear all".
/// ─────────────────────────────────────────────────────────────────────────────
class SheetHeader extends StatelessWidget {
  final String title;

  /// "3 active", shown beside the title when anything is on.
  final int activeCount;

  final VoidCallback? onClearAll;

  const SheetHeader({
    super.key,
    required this.title,
    this.activeCount = 0,
    this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.s12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: context.text.titleSmall),
            ),
          ),
          if (activeCount > 0) ...[
            Text(
              '$activeCount active',
              style: context.text.caption.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(width: AppSpacing.s12),
          ],
          if (onClearAll != null && activeCount > 0)
            TextButton(
              onPressed: onClearAll,
              child: Text(
                'Clear all',
                style: context.text.buttonSmall.copyWith(
                  color: colors.textPrimary,
                  decoration: TextDecoration.underline,
                  decorationColor: colors.textPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
