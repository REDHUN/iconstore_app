import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/format.dart';
import '../../../state/cart_state.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/fit_labels.dart';
import '../../repair_landing/widgets/repair_card.dart';
import '../../repair_landing/widgets/repair_phone_photo.dart';
import 'qty_stepper.dart';

final _inBrackets = RegExp(r'^(.*\S)\s*\(([^()]*[^()\s][^()]*)\)\s*$');

/// The name of a phone in the cart, and its kind: "Apple iPhone 14 (Black, 128
/// GB)" is one text, because the order uses it. Only what stands in brackets at
/// the very end is the kind; without that the name is shown as it is.
({String name, String? kind}) cartName(String name) {
  final parts = _inBrackets.firstMatch(name);
  return parts == null
      ? (name: name, kind: null)
      : (name: parts[1]!, kind: parts[2]!.trim());
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A phone in the cart: its photo, its name and price, how many of it, and the
/// bin.
///
/// It listens to its own quantity, so that one more of this phone draws this card
/// again and not the page.
/// ─────────────────────────────────────────────────────────────────────────────
class CartLine extends StatelessWidget {
  final CartItem item;
  final ValueChanged<int> onQuantity;
  final VoidCallback onRemove;

  const CartLine({
    super.key,
    required this.item,
    required this.onQuantity,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final qty = context.select<CartState, int>((_) => item.qty);
    final style = AppCart.name(context.text);
    final scale =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) /
        style.fontSize!;
    final large = scale > AppRepair.roomyScale;
    return RepairCard(
      radius: AppCart.cardR,
      child: LayoutBuilder(
        builder: (context, box) {
          final size = large ? AppCart.tileSmall : AppCart.tile;
          final room =
              box.maxWidth -
              AppCart.linePad * 2 -
              size.width -
              AppCart.wordsGap;
          final tile = _Photo(
            item.image,
            size: size,
            photo: large ? AppCart.photoSmall : AppCart.photo,
          );
          final words = _Words(
            item,
            qty: qty,
            room: room,
            nameLines: AppCart.nameLines(scale),
          );
          final foot = Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              QtyStepper(qty: qty, onChanged: onQuantity),
              AppPressable(
                onTap: onRemove,
                semanticLabel: 'Remove',
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: AppIcon(
                    AppGlyph.trash,
                    size: AppCart.bin,
                    color: context.market.quiet,
                  ),
                ),
              ),
            ],
          );

          // The bin reaches a little further out than the rest.
          const pad = EdgeInsets.fromLTRB(
            AppCart.linePad,
            AppCart.linePad,
            AppCart.linePad - AppCart.binOut,
            AppCart.linePad - AppCart.binOut,
          );
          if (large || room + AppCart.binOut < AppCart.footLeast) {
            return Padding(
              padding: pad,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      tile,
                      const SizedBox(width: AppCart.wordsGap),
                      Expanded(child: words),
                    ],
                  ),
                  const SizedBox(height: AppCart.footGap),
                  foot,
                ],
              ),
            );
          }
          return Padding(
            padding: pad,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppCart.binOut),
                      child: tile,
                    ),
                  ),
                  const SizedBox(width: AppCart.wordsGap),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppCart.footGap,
                          ),
                          child: words,
                        ),
                        foot,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  final String? url;
  final Size size;
  final double photo;

  const _Photo(this.url, {required this.size, required this.photo});

  @override
  Widget build(BuildContext context) => Container(
    width: size.width,
    height: size.height,
    padding: EdgeInsets.symmetric(
      horizontal: AppSpacing.s8,
      vertical: (size.height - photo) / 2,
    ),
    decoration: BoxDecoration(
      gradient: AppCart.photoGround(context.colors),
      borderRadius: AppCart.tileR,
    ),
    child: ExcludeSemantics(child: RepairPhonePhoto(url)),
  );
}

/// The name, the kind and the price, read out in one go.
class _Words extends StatelessWidget {
  final CartItem item;
  final int qty;
  final double room;
  final int? nameLines;

  const _Words(
    this.item, {
    required this.qty,
    required this.room,
    required this.nameLines,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final (:name, :kind) = cartName(item.name);
    final price = inr(item.price * qty);
    // With one phone it would be the same price a second time.
    final each = qty > 1 ? '${inr(item.price)} each' : null;
    final nameStyle = AppCart.name(text);
    final kindStyle = AppCart.kind(text);

    // One line that gets smaller before it is cut.
    Widget line(String words, TextStyle style) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(words, maxLines: 1, style: style),
    );

    return Semantics(
      container: true,
      label: [name, ?kind, price, ?each].join(', '),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(
          top: AppCart.wordsTop,
          right: AppCart.binOut,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              name,
              maxLines: nameLines,
              overflow: nameLines == null ? null : TextOverflow.ellipsis,
              textScaler: fitWords(
                context,
                labels: [name],
                style: nameStyle,
                room: room,
              ),
              style: nameStyle,
            ),
            if (kind != null) ...[
              const SizedBox(height: AppCart.kindTop),
              Text(
                kind,
                textScaler: fitWords(
                  context,
                  labels: [kind],
                  style: kindStyle,
                  room: room,
                ),
                style: kindStyle,
              ),
            ],
            const SizedBox(height: AppCart.priceTop),
            Wrap(
              spacing: AppCart.eachGap,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                line(price, AppCart.price(text)),
                if (each != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppCart.eachFoot),
                    child: line(each, AppCart.small(text)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
