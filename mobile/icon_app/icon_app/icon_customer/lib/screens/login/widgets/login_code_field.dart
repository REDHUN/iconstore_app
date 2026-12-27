import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../login_input.dart';

/// The code from the message: one text field, with six boxes drawn over it.
///
/// One, so that pasting, deleting and the code the phone fills in go on working,
/// and a screen reader meets one field. What the field itself draws is clear.
class LoginCodeField extends StatefulWidget {
  final TextEditingController controller;

  /// Told when the field is opened.
  final VoidCallback? onOpen;

  const LoginCodeField({super.key, required this.controller, this.onOpen});

  @override
  State<LoginCodeField> createState() => _LoginCodeFieldState();
}

class _LoginCodeFieldState extends State<LoginCodeField> {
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

  /// The cursor cannot be seen, so a tap on the first box must not leave it
  /// there.
  void _toTheEnd() => widget.controller.selection = TextSelection.collapsed(
    offset: widget.controller.text.length,
  );

  @override
  Widget build(BuildContext context) {
    final style = AppLogin.digit(context.text);
    final line =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    final height = math.max(
      AppLogin.digitHeight,
      line + 2 * AppLogin.digitRoom,
    );
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: ListenableBuilder(
              listenable: widget.controller,
              builder: (context, _) => _boxes(context, style),
            ),
          ),
          TextSelectionTheme(
            data: const TextSelectionThemeData(
              selectionColor: AppPalette.transparent,
              selectionHandleColor: AppPalette.transparent,
            ),
            child: Semantics(
              label: 'Verification code',
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                autofocus: true,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: const [LoginCodeFormatter()],
                onTap: _toTheEnd,
                showCursor: false,
                magnifierConfiguration: TextMagnifierConfiguration.disabled,
                style: style.copyWith(color: AppPalette.transparent),
                decoration: InputDecoration(
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  // All of it can be tapped and held.
                  contentPadding: EdgeInsets.symmetric(
                    vertical: (height - line) / 2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _boxes(BuildContext context, TextStyle style) {
    final code = widget.controller.text;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < AppLogin.digits; i++) ...[
          if (i > 0) const SizedBox(width: AppLogin.digitGap),
          Expanded(
            child: AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.press),
              alignment: Alignment.center,
              decoration: AppLogin.box(
                context.colors,
                open: _focus.hasFocus && i == code.length,
                filled: i < code.length,
                radius: AppLogin.digitR,
              ),
              child: i < code.length
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(code[i], style: style),
                    )
                  : null,
            ),
          ),
        ],
      ],
    );
  }
}
