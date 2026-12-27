import 'package:flutter/material.dart';

import '../../../common/widgets/booking_fields.dart' show AddressField;
import '../../../theme/theme.dart';

/// A field of the booking: its name stands small inside it, over what is typed.
///
/// What is wrong with it is said under it, when the form it is in is checked.
class SellField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String? autofill;
  final TextCapitalization capitals;
  final TextInputType? keyboard;
  final TextInputAction? action;
  final FormFieldValidator<String>? check;

  const SellField({
    super.key,
    required this.label,
    required this.controller,
    this.autofill,
    this.capitals = TextCapitalization.none,
    this.keyboard,
    this.action,
    this.check,
  });

  /// One of the fields of an address.
  SellField.address(AddressField field, {super.key})
    : label = field.label,
      controller = field.controller,
      autofill = field.autofill,
      capitals = field.capitals,
      keyboard = field.keyboard,
      action = field.action,
      check = field.check;

  @override
  State<SellField> createState() => _SellFieldState();
}

class _SellFieldState extends State<SellField> {
  late final _focus = FocusNode()..addListener(() => setState(() {}));

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return FormField<String>(
      validator: (_) => widget.check?.call(widget.controller.text),
      builder: (form) {
        final wrong = form.errorText;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onTap: _focus.requestFocus,
              excludeFromSemantics: true,
              child: AnimatedContainer(
                duration: AppMotion.of(context, AppMotion.press),
                constraints: const BoxConstraints(minHeight: AppSell.field),
                padding: AppSell.fieldPad,
                decoration: AppLogin.box(
                  context.colors,
                  open: _focus.hasFocus,
                  wrong: wrong != null,
                  radius: AppSell.fieldR,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // The field says it.
                    ExcludeSemantics(
                      child: Text(
                        // The star stays with its word.
                        widget.label.replaceAll(' *', '\u00A0*'),
                        style: AppSell.fieldName(text),
                      ),
                    ),
                    Semantics(
                      label: [widget.label, ?wrong].join(', '),
                      child: TextField(
                        controller: widget.controller,
                        focusNode: _focus,
                        keyboardType: widget.keyboard,
                        autofillHints: [?widget.autofill],
                        textCapitalization: widget.capitals,
                        textInputAction: widget.action,
                        style: AppSell.fieldTyped(text),
                        cursorColor: context.market.mark,
                        decoration: const InputDecoration(
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (wrong != null)
              ExcludeSemantics(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSell.fieldPad.left,
                    AppSell.fieldWrongTop,
                    AppSell.fieldPad.right,
                    0,
                  ),
                  child: Text(
                    wrong,
                    style: AppSell.fieldWrong(text, context.colors.danger),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
