import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_buttons.dart';
import '../../../ui/components/app_feedback.dart';
import '../../../ui/components/app_glyph.dart';
import 'login_benefit_row.dart';
import 'login_field.dart';
import 'login_link.dart';

typedef StaffCredentials = ({String login, String password});

/// Asks a member of staff for their Odoo login. Null when they did not go on.
Future<StaffCredentials?> askStaffLogin(BuildContext context) =>
    showAppSheet<StaffCredentials>(
      context: context,
      radius: AppLogin.panelR,
      builder: (_) => const _StaffLogin(),
    );

class _StaffLogin extends StatefulWidget {
  const _StaffLogin();

  @override
  State<_StaffLogin> createState() => _StaffLoginState();
}

class _StaffLoginState extends State<_StaffLogin> {
  final _login = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppLogin.side,
        AppSpacing.s8,
        AppLogin.side,
        math.max(AppSpacing.s24, MediaQuery.viewPaddingOf(context).bottom),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const LoginTile(
                AppGlyph.lock,
                size: AppLogin.sheetTile,
                iconSize: AppLogin.sheetTileIcon,
                radius: AppLogin.sheetTileR,
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text('Staff login', style: AppLogin.sheetTitle(text)),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s20),
          LoginField(label: 'Odoo login', controller: _login),
          const SizedBox(height: AppSpacing.s12),
          LoginField(label: 'Password', controller: _password, hidden: true),
          const SizedBox(height: AppSpacing.s20),
          PrimaryButton(
            label: 'Log in',
            height: AppLogin.control,
            radius: AppLogin.controlR,
            color: context.market.fill,
            labelStyle: AppLogin.button(text),
            onPressed: () => Navigator.pop(context, (
              login: _login.text,
              password: _password.text,
            )),
          ),
          const SizedBox(height: AppSpacing.s4),
          LoginLink(
            'Cancel',
            style: AppLogin.quietButton(text),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
