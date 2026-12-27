import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/fit_labels.dart';

/// A field of the login page, with its label above it.
class LoginField extends StatefulWidget {
  final String label;

  /// Set lighter after the label: "(new customers)".
  final String? labelRest;
  final TextEditingController controller;

  /// Stands before what is typed, with a line after it: "+91".
  final String? before;

  /// Shown while the field is empty, and the longest that is typed in a field
  /// with a [before]: neither is cut at a large text size.
  final String? hint;

  /// The line of the field is red.
  final bool wrong;
  final bool hidden;
  final TextInputType? keyboard;
  final Iterable<String>? autofill;
  final List<TextInputFormatter>? formatters;
  final TextCapitalization capitals;
  final TextInputAction? action;
  final ValueChanged<String>? onSubmitted;

  /// Told when the field is opened.
  final VoidCallback? onOpen;

  const LoginField({
    super.key,
    required this.label,
    required this.controller,
    this.labelRest,
    this.before,
    this.hint,
    this.wrong = false,
    this.hidden = false,
    this.keyboard,
    this.autofill,
    this.formatters,
    this.capitals = TextCapitalization.none,
    this.action,
    this.onSubmitted,
    this.onOpen,
  });

  @override
  State<LoginField> createState() => _LoginFieldState();
}

class _LoginFieldState extends State<LoginField> {
  late final _focus = FocusNode()..addListener(_focused);

  void _focused() {
    setState(() {});
    if (_focus.hasFocus) widget.onOpen?.call();
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final rest = widget.labelRest;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The field says it.
        ExcludeSemantics(
          child: Text.rich(
            TextSpan(
              text: widget.label,
              children: [
                if (rest != null)
                  TextSpan(text: ' $rest', style: AppLogin.labelRest(text)),
              ],
            ),
            style: AppLogin.label(text),
          ),
        ),
        const SizedBox(height: AppLogin.labelGap),
        GestureDetector(
          onTap: _focus.requestFocus,
          excludeFromSemantics: true,
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.press),
            constraints: const BoxConstraints(minHeight: AppLogin.control),
            padding: const EdgeInsets.symmetric(horizontal: AppLogin.fieldSide),
            alignment: Alignment.center,
            decoration: AppLogin.box(
              context.colors,
              open: _focus.hasFocus,
              wrong: widget.wrong,
            ),
            child: widget.before == null
                ? _input(context)
                : LayoutBuilder(
                    builder: (context, room) => _withBefore(context, room),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _withBefore(BuildContext context, BoxConstraints room) {
    final text = context.text;
    final gaps = AppSpacing.s12 + AppSize.hairline + AppLogin.fieldPad;
    final scaler = fitLabels(
      context,
      // The cursor stands behind the last digit.
      labels: ['${widget.before}${widget.hint ?? ''} '],
      style: AppLogin.typed(text),
      room: room.maxWidth - gaps,
    );
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Text(widget.before!, style: AppLogin.country(text)),
          ),
          Container(
            width: AppSize.hairline,
            height: AppLogin.ruleHeight,
            margin: const EdgeInsets.only(
              left: AppSpacing.s12,
              right: AppLogin.fieldPad,
            ),
            color: context.market.fieldEdge,
          ),
          Expanded(child: _input(context)),
        ],
      ),
    );
  }

  Widget _input(BuildContext context) {
    final rest = widget.labelRest;
    return Semantics(
      label: [widget.label, ?rest].join(' '),
      child: TextField(
        controller: widget.controller,
        focusNode: _focus,
        keyboardType: widget.keyboard,
        autofillHints: widget.autofill,
        inputFormatters: widget.formatters,
        obscureText: widget.hidden,
        textCapitalization: widget.capitals,
        textInputAction: widget.action,
        onSubmitted: widget.onSubmitted,
        style: AppLogin.typed(context.text),
        cursorColor: context.market.mark,
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: AppLogin.hint(context.text),
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: AppLogin.fieldPad,
          ),
        ),
      ),
    );
  }
}
