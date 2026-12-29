import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// A picture over words, together in the middle of the room there is.
///
/// The words come first. The picture gets what they leave: it is smaller where
/// there is little, and not there at all where it would be less than [least] of
/// its [size]. Words that do not fit by themselves are given the whole room, and
/// can scroll in it.
///
/// Asked how high it wants to be, it answers for the words alone, so that a page
/// filling the rest of the screen does not have to scroll for a picture.
/// ─────────────────────────────────────────────────────────────────────────────
class PictureOverWords extends MultiChildRenderObjectWidget {
  /// How large the picture is when there is room. It has to follow its box when
  /// that is smaller.
  final Size size;
  final double least;

  /// The room beside both, over the picture, and between the two.
  final EdgeInsets sides;
  final double top;
  final double gap;

  PictureOverWords({
    super.key,
    required this.size,
    required this.least,
    required this.sides,
    required this.top,
    required this.gap,
    required Widget picture,
    required Widget words,
  }) : super(children: [picture, words]);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPictureOverWords(size, least, sides, top, gap);

  @override
  void updateRenderObject(
    BuildContext context,
    // ignore: library_private_types_in_public_api
    _RenderPictureOverWords renderObject,
  ) => renderObject.set(size, least, sides, top, gap);
}

class _Part extends ContainerBoxParentData<RenderBox> {}

typedef _Places = ({Size whole, Size picture, Size words});

class _RenderPictureOverWords extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Part>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Part> {
  _RenderPictureOverWords(
    this._full,
    this._least,
    this._sides,
    this._top,
    this._gap,
  );

  Size _full;
  double _least;
  EdgeInsets _sides;
  double _top;
  double _gap;

  void set(Size full, double least, EdgeInsets sides, double top, double gap) {
    if (full == _full &&
        least == _least &&
        sides == _sides &&
        top == _top &&
        gap == _gap) {
      return;
    }
    _full = full;
    _least = least;
    _sides = sides;
    _top = top;
    _gap = gap;
    markNeedsLayout();
  }

  RenderBox get _picture => firstChild!;
  RenderBox get _words => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Part) child.parentData = _Part();
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _words.getMinIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _words.getMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) =>
      _words.getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _words.getMaxIntrinsicHeight(width);

  _Places _place(
    BoxConstraints box,
    Size Function(RenderBox child, BoxConstraints box) layout,
  ) {
    assert(box.hasBoundedWidth, 'PictureOverWords needs a width.');
    final words = layout(
      _words,
      BoxConstraints(
        minWidth: box.maxWidth,
        maxWidth: box.maxWidth,
        maxHeight: box.maxHeight,
      ),
    );
    final scale = math.min(
      1.0,
      math.min(
        (box.maxWidth - _sides.horizontal) / _full.width,
        (box.maxHeight - words.height - _top - _gap) / _full.height,
      ),
    );
    final picture = layout(
      _picture,
      BoxConstraints.tight(scale < _least ? Size.zero : _full * scale),
    );
    final height = picture.isEmpty
        ? words.height
        : _top + picture.height + _gap + words.height;
    return (
      whole: box.constrain(
        Size(box.maxWidth, box.hasBoundedHeight ? box.maxHeight : height),
      ),
      picture: picture,
      words: words,
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _place(constraints, (child, box) => child.getDryLayout(box)).whole;

  @override
  void performLayout() {
    final (:whole, :picture, :words) = _place(constraints, (child, box) {
      child.layout(box, parentUsesSize: true);
      return child.size;
    });
    size = whole;
    final (over, gap) = picture.isEmpty ? (0.0, 0.0) : (_top, _gap);
    final top =
        over + (whole.height - over - picture.height - gap - words.height) / 2;
    final middle = (_sides.left + whole.width - _sides.right) / 2;
    (_picture.parentData! as _Part).offset = Offset(
      middle - picture.width / 2,
      top,
    );
    (_words.parentData! as _Part).offset = Offset(
      0,
      top + picture.height + gap,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
