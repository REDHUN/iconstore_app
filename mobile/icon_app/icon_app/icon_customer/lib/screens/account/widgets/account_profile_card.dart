import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../common/widgets/person.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_buttons.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/drawing.dart';
import '../../../ui/components/fit_labels.dart';

/// Who is logged in, and the way to change it. For somebody who is not, a
/// welcome and the login.
class AccountProfileCard extends StatelessWidget {
  final Map<String, dynamic>? user;
  final VoidCallback onEditProfile;
  final VoidCallback onLogin;

  const AccountProfileCard({
    super.key,
    required this.user,
    required this.onEditProfile,
    required this.onLogin,
  });

  /// "98765 43210", easier to read than ten digits in a row.
  static String _grouped(String phone) => RegExp(r'^\d{10}$').hasMatch(phone)
      ? '${phone.substring(0, 5)} ${phone.substring(5)}'
      : phone;

  @override
  Widget build(BuildContext context) {
    final user = this.user;
    if (user == null) return _Welcome(onLogin: onLogin);

    final text = context.text;
    final name = '${user['name'] ?? ''}'.trim();
    final shown = name.isEmpty ? 'iCON customer' : name;
    final phone = '${user['phone'] ?? ''}'.trim();
    final number = phone.isEmpty ? '' : '+91 ${_grouped(phone)}';
    final words = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PersonName(shown, style: AppAccount.name(text)),
          if (number.isNotEmpty) Text(number, style: AppAccount.number(text)),
        ],
      ),
    );
    final disc = InitialDisc(
      name: name,
      size: AppAccount.avatar,
      icon: AppAccount.avatarIcon,
      letter: AppAccount.letter,
    );
    final edit = _Edit(onTap: onEditProfile);

    return Container(
      padding: AppAccount.profilePad,
      decoration: softCard(context, AppAccount.profileR),
      child: LayoutBuilder(
        builder: (context, box) {
          final beside =
              box.maxWidth -
              AppAccount.avatar -
              AppAccount.profileGap -
              AppAccount.editGap -
              AppAccount.edit;
          // Large words get the whole width, under the circle and the pencil,
          // rather than a number in two parts or a name in small letters.
          final scaler = MediaQuery.textScalerOf(context);
          final style = AppAccount.name(text);
          final size = style.fontSize!;
          final fit = fitWords(
            context,
            labels: [shown],
            style: style,
            room: beside,
          );
          final under =
              fit.scale(size) < scaler.scale(size) * AppAccount.nameLeast ||
              labelWidth(context, number, AppAccount.number(text), scaler) >
                  beside;
          final row = Row(
            children: [
              disc,
              const SizedBox(width: AppAccount.profileGap),
              Expanded(child: under ? const SizedBox() : words),
              const SizedBox(width: AppAccount.editGap),
              edit,
            ],
          );
          if (!under) return row;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              row,
              const SizedBox(height: AppAccount.wordsTop),
              words,
            ],
          );
        },
      ),
    );
  }
}

/// The round button with the pencil.
class _Edit extends StatelessWidget {
  final VoidCallback onTap;

  const _Edit({required this.onTap});

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onTap,
    semanticLabel: 'Edit profile',
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Container(
        width: AppAccount.edit,
        height: AppAccount.edit,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppAccount.editGround(context.colors),
          shape: BoxShape.circle,
        ),
        child: AppIcon(
          AppGlyph.pencil,
          size: AppAccount.editIcon,
          color: AppMarket.ink(context.text),
        ),
      ),
    ),
  );
}

class _Welcome extends StatelessWidget {
  final VoidCallback onLogin;

  const _Welcome({required this.onLogin});

  static const _title = 'Welcome to iCON';

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final scaler = MediaQuery.textScalerOf(context);
    const pad = AppAccount.welcomePad;

    return LayoutBuilder(
      builder: (context, box) {
        // The words come first; the boy has what they leave.
        final title = labelWidth(
          context,
          _title,
          AppAccount.welcome(text),
          scaler,
        );
        final words = scaler.scale(AppAccount.welcomeWords);
        final boy = AppAccount.boyScale(
          box.maxWidth - pad - math.max(title, words),
        );

        return DecoratedBox(
          decoration: softCard(context, AppAccount.profileR),
          child: ClipRRect(
            borderRadius: AppAccount.profileR,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(
                  children: [
                    if (boy > 0)
                      // As much of him as is over the edge of the button.
                      Positioned.fill(
                        child: ClipRect(
                          child: Stack(
                            children: [
                              Align(
                                alignment: Alignment.bottomRight,
                                child: SizedBox(
                                  width: AppAccount.boyRoom * boy,
                                  height: AppAccount.welcomeTop * boy,
                                  child: _Boy(scale: boy),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: boy > 0 ? AppAccount.welcomeTop : 0,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          pad,
                          pad,
                          pad,
                          AppAccount.buttonTop,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                _title,
                                style: AppAccount.welcome(text),
                              ),
                            ),
                            const SizedBox(height: AppAccount.welcomeTextTop),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: boy > 0 ? words : double.infinity,
                              ),
                              child: Text(
                                'Log in to track orders, pickups and repairs.',
                                style: AppAccount.welcomeText(text),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(pad, 0, pad, pad),
                  child: PrimaryButton(
                    label: 'Log in or sign up',
                    onPressed: onLogin,
                    height: AppAccount.button,
                    radius: AppAccount.buttonR,
                    color: context.market.fill,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The boy with his phone, in front of a round light.
class _Boy extends StatelessWidget {
  final double scale;

  const _Boy({required this.scale});

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        right: AppAccount.lightRight * scale,
        top: AppAccount.lightTop * scale,
        width: AppAccount.light * scale,
        height: AppAccount.light * scale,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppRepair.light(context.colors),
            shape: BoxShape.circle,
          ),
        ),
      ),
      Positioned(
        right: AppAccount.boyRight * scale,
        top: AppAccount.boyTop * scale,
        width: AppAccount.boySize.width * scale,
        height: AppAccount.boySize.height * scale,
        child: Drawing(
          AppAccount.boy,
          height: AppAccount.boySize.height * scale,
        ),
      ),
    ],
  );
}
