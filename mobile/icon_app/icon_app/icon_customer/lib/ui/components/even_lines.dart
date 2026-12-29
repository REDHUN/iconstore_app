import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'fit_labels.dart';

/// A sentence in the middle, in lines about equally long and with no word alone
/// on the last. See [evenWidth].
///
/// It can also be asked how high it will be, which a [LayoutBuilder] cannot: a
/// page that fills what is left of the screen asks that first.
class EvenLines extends StatelessWidget {
  final String words;
  final TextStyle style;

  const EvenLines(this.words, {super.key, required this.style});

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return Center(
      heightFactor: 1,
      child: _Even(
        widthIn: (room) =>
            evenWidth(context, words, style, width: room, scaler: scaler),
        child: Text(words, textAlign: TextAlign.center, style: style),
      ),
    );
  }
}

typedef _WidthIn = double Function(double room);

class _Even extends SingleChildRenderObjectWidget {
  final _WidthIn widthIn;

  const _Even({required this.widthIn, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderEven(widthIn);

  @override
  void updateRenderObject(BuildContext context, _RenderEven renderObject) =>
      renderObject.widthIn = widthIn;
}

class _RenderEven extends RenderProxyBox {
  _RenderEven(this._widthIn);

  _WidthIn _widthIn;
  set widthIn(_WidthIn value) {
    _widthIn = value;
    markNeedsLayout();
  }

  double _width(double room) =>
      room.isFinite ? _widthIn(room) : child!.getMaxIntrinsicWidth(room);

  BoxConstraints _inner(BoxConstraints constraints) =>
      BoxConstraints.tightFor(width: _width(constraints.maxWidth));

  @override
  double computeMinIntrinsicHeight(double width) =>
      child!.getMinIntrinsicHeight(_width(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      child!.getMaxIntrinsicHeight(_width(width));

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(child!.getDryLayout(_inner(constraints)));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => child!.getDryBaseline(_inner(constraints), baseline);

  @override
  void performLayout() {
    child!.layout(_inner(constraints), parentUsesSize: true);
    size = constraints.constrain(child!.size);
  }
}
