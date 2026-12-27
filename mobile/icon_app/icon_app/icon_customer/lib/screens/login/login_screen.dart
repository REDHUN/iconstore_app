import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../state/auth_state.dart';
import '../../theme/theme.dart';
import 'login_view_model.dart';
import 'widgets/login_benefit_row.dart';

/// Opens the login screen if needed. Returns true when the user is logged in.
Future<bool> ensureLoggedIn(BuildContext context) async {
  final auth = context.read<AuthState>();
  if (auth.loggedIn) return true;
  await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => const LoginScreen(),
      fullscreenDialog: true,
    ),
  );
  return auth.loggedIn;
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => LoginViewModel(c.read<AuthState>()),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatelessWidget {
  const _LoginView();

  Future<void> _send(BuildContext context) async {
    final vm = context.read<LoginViewModel>();
    final ok = await vm.sendOtp();
    if (!ok && context.mounted && vm.error != null) {
      showMessage(context, vm.error!);
    }
  }

  Future<void> _verify(BuildContext context) async {
    final vm = context.read<LoginViewModel>();
    final result = await vm.verifyOtp();
    if (!context.mounted) return;
    if (!result.success) {
      if (vm.error != null) showMessage(context, vm.error!);
      return;
    }
    if (result.isStaff) {
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _staffPasswordLogin(BuildContext context) async {
    final login = TextEditingController();
    final password = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Staff login'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: login,
              decoration: const InputDecoration(labelText: 'Odoo login'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Log in'),
          ),
        ],
      ),
    );
    final credentials = (login: login.text, password: password.text);
    login.dispose();
    password.dispose();

    if (ok != true || !context.mounted) return;
    final vm = context.read<LoginViewModel>();
    final success = await vm.staffPasswordLogin(
      credentials.login,
      credentials.password,
    );
    if (!context.mounted) return;
    if (success) {
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else if (vm.error != null) {
      showMessage(context, vm.error!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canClose = Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: context.colors.pageGround,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            decoration: BoxDecoration(
              color: context.colors.mainBlock,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(32),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              24,
              MediaQuery.of(context).padding.top + 16,
              24,
              36,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (canClose)
                  CircleIconButton(
                    Icons.close,
                    tooltip: 'Close',
                    dark: true,
                    onTap: () => Navigator.pop(context),
                  )
                else
                  const SizedBox(height: 44),
                const SizedBox(height: 40),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Image.asset(
                      'assets/branding/icon_logo.png',
                      height: 38,
                      filterQuality: FilterQuality.high,
                      color: context.colors.textOnInverse,
                      semanticLabel: 'iCON',
                    ),
                    const SizedBox(width: 4),
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(bottom: 3),
                      decoration: BoxDecoration(
                        color: context.colors.markOn(context.colors.mainBlock),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Selector<LoginViewModel, bool>(
                  selector: (_, vm) => vm.otpSent,
                  builder: (context, otpSent, _) {
                    final phone = context.read<LoginViewModel>().phone;
                    return Text(
                      otpSent
                          ? 'Enter the 6-digit code we sent to +91 $phone.'
                          : 'Log in or create an account in seconds.',
                      style: TextStyle(
                        color: context.colors.textOnInverseMuted,
                        fontSize: 22,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.4,
                        height: 1.3,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Consumer<LoginViewModel>(
              builder: (context, vm, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: vm.otpSent
                    ? _otpStep(context, vm)
                    : _phoneStep(context, vm),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _phoneStep(BuildContext context, LoginViewModel vm) => [
    Text(
      'Mobile number',
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: context.colors.textSecondary,
      ),
    ),
    const SizedBox(height: 8),
    Container(
      height: 58,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.colors.mainInk, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: context.colors.borderHairline),
              ),
            ),
            child: const Text(
              '+91',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: TextField(
              controller: vm.phoneController,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onSubmitted: (_) => vm.busy ? null : _send(context),
              style: const TextStyle(fontSize: 17, letterSpacing: 0.7),
              decoration: const InputDecoration(
                hintText: '98765 43210',
                counterText: '',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 14),
              ),
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: 8),
    Text(
      'We’ll text you a 6-digit code. New here? We’ll ask your name next.',
      style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
    ),
    const SizedBox(height: 20),
    FilledButton(
      onPressed: vm.busy ? null : () => _send(context),
      child: Text(vm.busy ? 'Sending…' : 'Get OTP'),
    ),
    const SizedBox(height: 28),
    Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surfaceMuted,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LoginBenefitRow('Track orders, pickups and repairs live'),
          SizedBox(height: 12),
          LoginBenefitRow('Save quotes and come back to them'),
          SizedBox(height: 12),
          LoginBenefitRow('Get paid to your saved UPI ID'),
        ],
      ),
    ),
    const SizedBox(height: 28),
    ..._footer(context, vm),
  ];

  List<Widget> _otpStep(BuildContext context, LoginViewModel vm) => [
    Text(
      'Verification code',
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: context.colors.textSecondary,
      ),
    ),
    const SizedBox(height: 8),
    TextField(
      controller: vm.codeController,
      keyboardType: TextInputType.number,
      maxLength: 6,
      autofocus: true,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 26,
        letterSpacing: 12,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        counterText: '',
        hintText: '••••••',
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: context.colors.mainInk, width: 1.5),
        ),
      ),
    ),
    if (vm.devCode != null)
      Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: context.colors.accentWash,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'Test mode · your code is ${vm.devCode}',
          style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
        ),
      ),
    const SizedBox(height: 16),
    TextField(
      controller: vm.nameController,
      autofillHints: const [AutofillHints.name],
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.done,
      decoration: const InputDecoration(labelText: 'Your name (new customers)'),
    ),
    const SizedBox(height: 20),
    FilledButton(
      onPressed: vm.busy ? null : () => _verify(context),
      child: Text(vm.busy ? 'Verifying…' : 'Verify & continue'),
    ),
    const SizedBox(height: 4),
    TextButton(
      onPressed: vm.busy ? null : vm.changeNumber,
      child: const Text('Change number'),
    ),
    const SizedBox(height: 20),
    ..._footer(context, vm),
  ];

  List<Widget> _footer(BuildContext context, LoginViewModel vm) => [
    Text(
      'By continuing you agree to the iCON Terms and Privacy policy.',
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 12,
        height: 1.5,
        color: context.colors.textSecondary,
      ),
    ),
    const SizedBox(height: 12),
    const Divider(),
    TextButton.icon(
      onPressed: vm.busy ? null : () => _staffPasswordLogin(context),
      icon: const Icon(Icons.lock_outline, size: 16),
      label: const Text('Staff login', style: TextStyle(fontSize: 13)),
      style: TextButton.styleFrom(
        foregroundColor: context.colors.textSecondary,
      ),
    ),
  ];
}
