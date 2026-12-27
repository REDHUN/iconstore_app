import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The text size at which every one of [labels] fits in [room] on one line.
///
/// The phone's own setting, unless the longest label will not fit at it, and
/// then the largest size at which it does — for all of them. Shrinking only the
/// label that is too long puts tabs of two sizes side by side, and the small one
/// reads as the least important rather than as the longest.
TextScaler fitLabels(
  BuildContext context, {
  required Iterable<String> labels,
  required TextStyle style,
  required double room,
}) {
  final scaler = MediaQuery.textScalerOf(context);
  final widest = labels.fold(0.0, (widest, label) {
    final width = labelWidth(context, label, style, scaler);
    return width > widest ? width : widest;
  });
  if (widest <= room || room <= 0) return scaler;

  final size = style.fontSize!;
  // A whisker under, so that rounding cannot push the last letter over.
  return TextScaler.linear(scaler.scale(size) / size * room / widest * 0.99);
}

/// The text size at which no word in [labels] is wider than [room], for a label
/// that may wrap. A word broken in the middle is harder to read than a slightly
/// smaller one.
TextScaler fitWords(
  BuildContext context, {
  required Iterable<String> labels,
  required TextStyle style,
  required double room,
}) => fitLabels(
  context,
  labels: labels.expand((label) => label.split(RegExp(r'\s+'))),
  style: style,
  room: room,
);

/// The text size at which each of [labels] takes no more than [lines] lines in
/// [room], and no word of them is broken.
TextScaler fitLines(
  BuildContext context, {
  required Iterable<String> labels,
  required TextStyle style,
  required double room,
  required int lines,
}) {
  var scaler = fitWords(context, labels: labels, style: style, room: room);
  final size = style.fontSize!;
  while (scaler.scale(size) > size / 2 &&
      labels.any(
        (label) =>
            linesOf(
              context,
              label,
              style,
              width: room,
              max: lines + 1,
              scaler: scaler,
            ) >
            lines,
      )) {
    scaler = TextScaler.linear(scaler.scale(size) / size * 0.96);
  }
  return scaler;
}

/// [words] and the text size at which they take no more than [lines] lines of
/// [width]: a little smaller, down to [least] of the size they have, and then
/// with the last words left out. No word is ever cut.
({String words, TextScaler scaler}) fitWhole(
  BuildContext context,
  String words,
  TextStyle style, {
  required double width,
  required int lines,
  required double least,
}) {
  final own = MediaQuery.textScalerOf(context);
  final size = style.fontSize!;
  final base = own.scale(size) / size;

  bool fits(String words, TextScaler scaler) =>
      // Not the space of "128 GB", which does not break.
      words
          .split(' ')
          .every((w) => labelWidth(context, w, style, scaler) <= width) &&
      linesOf(
            context,
            words,
            style,
            width: width,
            max: lines + 1,
            scaler: scaler,
          ) <=
          lines;

  if (width <= 0 || fits(words, own)) return (words: words, scaler: own);
  for (var part = 0.96; part > least; part -= 0.04) {
    final scaler = TextScaler.linear(base * part);
    if (fits(words, scaler)) return (words: words, scaler: scaler);
  }
  final small = TextScaler.linear(base * least);
  final all = words.split(' ');
  for (var left = all.length - 1; left > 0; left--) {
    // "Violet …" and not "Violet, …".
    final kept = all.take(left).join(' ').replaceFirst(RegExp(r'[,;:]$'), '');
    final some = '$kept\u00A0…';
    if (fits(some, small)) return (words: some, scaler: small);
  }
  final first = all.length == 1 ? words : '${all.first}\u00A0…';
  final wide = labelWidth(context, first, style, small);
  return (
    words: first,
    scaler: TextScaler.linear(base * least * (width / wide).clamp(0, 1) * 0.99),
  );
}

/// How wide [label] comes out on one line.
double labelWidth(
  BuildContext context,
  String label,
  TextStyle style,
  TextScaler scaler,
) {
  final painter = TextPainter(
    text: TextSpan(text: label, style: style),
    textDirection: Directionality.of(context),
    textScaler: scaler,
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// How many lines [words] take in [width], no more than [max].
int linesOf(
  BuildContext context,
  String words,
  TextStyle style, {
  required double width,
  required int max,
  TextScaler? scaler,
}) {
  if (words.isEmpty) return 0;
  final painter = TextPainter(
    text: TextSpan(text: words, style: style),
    textDirection: Directionality.of(context),
    textScaler: scaler ?? MediaQuery.textScalerOf(context),
    maxLines: max,
  )..layout(maxWidth: width);
  final lines = painter.computeLineMetrics().length;
  painter.dispose();
  return lines;
}

/// The narrowest box in which [words] take no more lines than they do in
/// [width]. The lines then come out about equally long, and no word is left
/// alone on the last one.
double evenWidth(
  BuildContext context,
  String words,
  TextStyle style, {
  required double width,
  TextScaler? scaler,
}) {
  final painter = TextPainter(
    text: TextSpan(text: words, style: style),
    textDirection: Directionality.of(context),
    textScaler: scaler ?? MediaQuery.textScalerOf(context),
  )..layout(maxWidth: width);
  final lines = painter.computeLineMetrics().length;
  if (lines == 1) {
    painter.dispose();
    return width;
  }
  // Never narrower than a word: it would be broken, and that may well take no
  // more lines.
  final by = scaler ?? MediaQuery.textScalerOf(context);
  final word = words
      .split(RegExp(r'\s+'))
      .fold(
        0.0,
        (most, w) => math.max(most, labelWidth(context, w, style, by)),
      );
  var tooNarrow = math.min(word, width);
  var wideEnough = width;
  while (wideEnough - tooNarrow > 1) {
    final middle = (tooNarrow + wideEnough) / 2;
    painter.layout(maxWidth: middle);
    if (painter.computeLineMetrics().length > lines) {
      tooNarrow = middle;
    } else {
      wideEnough = middle;
    }
  }
  painter.dispose();
  return wideEnough;
}
