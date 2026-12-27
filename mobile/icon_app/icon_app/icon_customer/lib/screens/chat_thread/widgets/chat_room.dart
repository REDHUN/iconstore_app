import '../../../theme/theme.dart';

/// What there is room for on the page beside the messages, of which at least
/// [AppChat.messagesLeast] stays free. With the keyboard open on a small phone
/// the card of the ad goes first, then the quick replies, and then the safety
/// note scrolls with the messages. Last, the message box does not grow as far.
///
/// With large words the note may be so high that there is room for the other two
/// once it scrolls. Then it is the only one that goes: without them a buyer who
/// needs large words could not make an offer.
class ChatRoom {
  final bool card;
  final bool quick;

  /// The safety note stands over the messages and not in the list.
  final bool note;

  /// How many lines the message box may have.
  final int lines;

  const ChatRoom._({
    required this.card,
    required this.quick,
    required this.note,
    required this.lines,
  });

  /// [height] is what the page has over the keyboard, [fixed] what is always
  /// there: the top, and what is round the message box. The others are the
  /// heights of the parts, 0 for one that this chat does not have.
  factory ChatRoom.within(
    double height, {
    required double fixed,
    required double card,
    required double quick,
    required double note,
    required int typed,
    required double Function(int lines) box,
  }) {
    var lines = typed;
    var free = height - fixed - box(lines) - card - quick - note;
    bool gives(double part) {
      if (free >= AppChat.messagesLeast) return false;
      free += part;
      return true;
    }

    var cardGoes = gives(card);
    var quickGoes = gives(quick);
    final noteGoes = gives(note);
    if (noteGoes && free - card - quick >= AppChat.messagesLeast) {
      cardGoes = quickGoes = false;
      free -= card + quick;
    }
    while (lines > 1 && gives(box(lines) - box(lines - 1))) {
      lines--;
    }
    return ChatRoom._(
      card: !cardGoes,
      quick: !quickGoes,
      note: !noteGoes,
      // Until it is full it may grow: that is looked at again with each line.
      lines: lines < typed ? lines : AppChat.boxLines,
    );
  }
}
