import 'dart:async';

import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/listing_picture.dart';
import '../../../theme/theme.dart';

/// The photo of a phone from the catalogue, as high as the box it is given.
///
/// The files have clear room round the phone, more of it in one than in another.
/// It is left out here, so that all phones are equally high.
class RepairPhonePhoto extends StatefulWidget {
  final String? url;

  /// At the left of its box and not in the middle.
  final bool atStart;

  /// On a coloured ground: the corners of the white piece that a photo with a white
  /// ground of its own stands on. One with a clear ground needs none.
  final BorderRadius? plate;

  /// On that white piece whatever the file is like: the server says that the photo
  /// has not been cut out.
  final bool onPlate;

  /// In the middle of its box and not on the foot of it.
  final bool centred;

  const RepairPhonePhoto(
    this.url, {
    super.key,
    this.atStart = false,
    this.plate,
    this.onPlate = false,
    this.centred = false,
  });

  @override
  State<RepairPhonePhoto> createState() => _RepairPhonePhotoState();
}

class _RepairPhonePhotoState extends State<RepairPhonePhoto> {
  /// Null until it is known.
  PictureShape? _shape;

  String get _url => (widget.url ?? '').trim();

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(RepairPhonePhoto old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _ask();
  }

  void _ask() {
    final url = _url;
    _shape = ListingPicture.knownShape(url);
    if (_shape != null || url.isEmpty) return;
    unawaited(
      ListingPicture.shapeOf(url).then((shape) {
        if (mounted && _url == url) {
          setState(() => _shape = shape ?? PictureShape.photo);
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (_url.isEmpty) return _none(box);
      final shape = _shape;
      if (shape == null) return const SizedBox.expand();
      final room = Offset.zero & box.biggest;
      final plate = shape.clear && !widget.onPlate ? null : widget.plate;
      final free = plate == null ? room : AppRepair.platePad.deflateRect(room);
      var place = shape.clear ? shape.placeIn(free) : free;
      if (shape.clear && widget.centred) {
        final phone = shape.phone.height * place.height;
        place = place.translate(0, (phone - free.height) / 2);
      }
      if (shape.clear && widget.atStart) {
        place = place.translate(
          -place.left - shape.phone.left * place.width,
          0,
        );
      }
      return Stack(
        clipBehavior: Clip.none,
        children: [
          if (plate != null)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: plate,
                ),
              ),
            ),
          Positioned.fromRect(
            rect: place,
            child: Image(
              image: ResizeImage(
                ListingPicture.picture(_url),
                width: (place.width * MediaQuery.devicePixelRatioOf(context))
                    .round(),
              ),
              fit: shape.clear ? BoxFit.fill : BoxFit.contain,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => _none(box),
              frameBuilder: (context, child, frame, ready) => ready
                  ? child
                  : AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: AppMotion.of(context, AppMotion.standard),
                      child: child,
                    ),
            ),
          ),
        ],
      );
    },
  );

  Widget _none(BoxConstraints box) =>
      Center(child: PhoneMock(height: box.maxHeight * AppRepair.noPhoto));
}
