import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/format.dart';
import '../../theme/theme.dart';
import 'fit_labels.dart';

/// Numbers only, no more than [digits] of them, with the commas put in while they
/// are typed.
class AmountFormatter extends TextInputFormatter {
  final int digits;

  const AmountFormatter(this.digits);

  static String _digits(String text) => text.replaceAll(RegExp(r'\D'), '');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue old,
    TextEditingValue now,
  ) {
    var typed = _digits(now.text);
    final end = now.selection.isValid ? now.selection.end : now.text.length;
    // The cursor stays behind as many digits, counted from the end.
    final behind = _digits(now.text.substring(end)).length;

    // Only a comma was deleted: the digit on that side of it was meant.
    var after = behind;
    if (typed == _digits(old.text) && now.text.length < old.text.length) {
      final back = old.selection.baseOffset > now.selection.baseOffset;
      final at = typed.length - behind - (back ? 1 : 0);
      if (at >= 0 && at < typed.length) {
        typed = typed.replaceRange(at, at + 1, '');
        after = typed.length - at;
      }
    }
    if (typed.isEmpty) return TextEditingValue.empty;
    if (typed.length > digits) return old;
    final text = amountText(int.parse(typed));

    var at = text.length;
    while (at > 0 && after > 0) {
      at--;
      if (text[at] != ',') after--;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: at),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A field for an amount in large figures, with ₹ in front of it: the offer of a
/// buyer, and the price of an ad. [amountOf] reads what is in it.
/// ─────────────────────────────────────────────────────────────────────────────
class AmountField extends StatefulWidget {
  final TextEditingController controller;

  /// What a screen reader says.
  final String label;
  final int digits;
  final double height;
  final BorderRadius radius;
  final TextStyle style;
  final String? hint;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;

  /// With the coloured line of the other fields of its page, while it is typed in
  /// and when something is [wrong] with it.
  final bool lit;
  final bool wrong;

  const AmountField({
    super.key,
    required this.controller,
    required this.label,
    required this.digits,
    required this.height,
    required this.radius,
    required this.style,
    this.hint,
    this.autofocus = false,
    this.onSubmitted,
    this.lit = false,
    this.wrong = false,
  });

  @override
  State<AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<AmountField> {
  late final _focus = FocusNode()..addListener(() => setState(() {}));

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final hint = widget.hint;
    return Container(
      constraints: BoxConstraints(minHeight: widget.height),
      padding: AppChat.offerFieldPad,
      alignment: Alignment.center,
      decoration: AppLogin.box(
        context.colors,
        open: widget.lit && _focus.hasFocus,
        wrong: widget.wrong,
        radius: widget.radius,
      ),
      child: LayoutBuilder(
        builder: (context, box) => ValueListenableBuilder(
          valueListenable: widget.controller,
          builder: (context, typed, _) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              // A long amount gets smaller, so that all of it is seen.
              textScaler: fitLabels(
                context,
                labels: ['₹${typed.text.isEmpty ? hint ?? '' : typed.text}'],
                style: style,
                room: box.maxWidth - AppChat.offerSignGap - AppChat.cursor,
              ),
            ),
            child: Row(
              children: [
                ExcludeSemantics(child: Text('₹', style: style)),
                const SizedBox(width: AppChat.offerSignGap),
                Expanded(
                  child: Semantics(
                    label: widget.label,
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      autofocus: widget.autofocus,
                      keyboardType: TextInputType.number,
                      inputFormatters: [AmountFormatter(widget.digits)],
                      onSubmitted: widget.onSubmitted,
                      style: style,
                      cursorColor: context.market.mark,
                      decoration: InputDecoration(
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.s12,
                        ),
                        hintText: hint,
                        hintStyle: style.copyWith(
                          color: AppMarket.hint(context.text).color,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
