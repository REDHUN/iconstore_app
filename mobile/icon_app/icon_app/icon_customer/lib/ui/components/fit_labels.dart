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
}) {
  final painter = TextPainter(
    text: TextSpan(text: words, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout(maxWidth: width);
  final lines = painter.computeLineMetrics().length;
  if (lines == 1) {
    painter.dispose();
    return width;
  }
  var tooNarrow = 0.0;
  var wideEnough = width;
  while (wideEnough - tooNarrow > 1) {
    final middle = (tooNarrow + wideEnough) / 2;
    painter.layout(maxWidth: middle);
    // A word that is itself too long is broken, which takes more lines too.
    if (painter.computeLineMetrics().length > lines) {
      tooNarrow = middle;
    } else {
      wideEnough = middle;
    }
  }
  painter.dispose();
  return wideEnough;
}
