import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/shop_pages.dart';
import '../../common/widgets/common.dart';
import '../../state/auth_state.dart';
import '../../theme/theme.dart';
import '../../ui/components/app_buttons.dart';
import '../../ui/components/app_glyph.dart';
import '../../ui/components/fit_labels.dart';
import '../splash/widgets/splash_sky.dart';
import 'login_input.dart';
import 'login_view_model.dart';
import 'widgets/google_button.dart';
import 'widgets/login_benefit_row.dart';
import 'widgets/login_code_field.dart';
import 'widgets/login_field.dart';
import 'widgets/login_link.dart';
import 'widgets/login_top.dart';
import 'widgets/staff_login_sheet.dart';

/// Opens the login screen if needed. Returns true when the user is logged in,
/// and the shop has a number to reach them on.
Future<bool> ensureLoggedIn(BuildContext context) async {
  final auth = context.read<AuthState>();
  bool ready() => auth.loggedIn && !auth.needsPhone;
  if (ready()) return true;
  await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => const LoginScreen(),
      fullscreenDialog: true,
    ),
  );
  return ready();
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

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView>
    with SingleTickerProviderStateMixin {
  final _scroll = ScrollController();

  /// The button under the fields, which the keyboard must not cover either.
  final _button = GlobalKey();

  late final _openTerms = TapGestureRecognizer()
    ..onTap = () => openShopPage(context, ShopPage.terms);
  late final _openPrivacy = TapGestureRecognizer()
    ..onTap = () => openShopPage(context, ShopPage.privacy);

  /// 0 with the pictures, 1 with the panel up under the logo. It has its curve
  /// in it.
  late final AnimationController _lift;
  late final AppLifecycleListener _app;

  /// False while the app is in the background, where nothing floats.
  bool _awake = true;

  /// How much of the screen the keyboard covers. That of a sheet over this page
  /// is not ours.
  double _keyboard = 0;
  bool get _typing => _keyboard > 0;

  @override
  void initState() {
    super.initState();
    _lift = AnimationController(vsync: this, duration: AppLogin.lift)
      // The fields keep themselves in view while the panel is on its way, so
      // the last word is said when it is there.
      ..addStatusListener((_) {
        if (!_lift.isAnimating) _reveal();
      });
    _app = AppLifecycleListener(
      onShow: () => setState(() => _awake = true),
      onHide: () => setState(() => _awake = false),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final keyboard = ModalRoute.isCurrentOf(context) ?? true
        ? MediaQuery.viewInsetsOf(context).bottom
        : 0.0;
    if (keyboard == _keyboard) return;
    final was = _typing;
    _keyboard = keyboard;
    if (was != _typing) {
      final to = _typing ? 1.0 : 0.0;
      if (AppMotion.reduced(context)) {
        _lift.value = to;
      } else {
        unawaited(_lift.animateTo(to, curve: AppLogin.liftCurve));
      }
    }
    _reveal();
  }

  @override
  void dispose() {
    _app.dispose();
    _lift.dispose();
    _scroll.dispose();
    _openTerms.dispose();
    _openPrivacy.dispose();
    super.dispose();
  }

  LoginLayout get _layout => LoginLayout(
    MediaQuery.sizeOf(context),
    MediaQuery.viewPaddingOf(context),
  );

  /// Scrolls the panel so far that the open field and the button under it are
  /// both above the keyboard, and back when it goes.
  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_scroll.hasClients) return;
    var to = 0.0;
    final button = _button.currentContext?.findRenderObject();
    if (_typing && button is RenderBox && button.attached) {
      final view = RenderAbstractViewport.of(button);
      double top(RenderObject part) => view.getOffsetToReveal(part, 0).offset;
      // What there is to see of the panel once it has gone up.
      final room =
          MediaQuery.sizeOf(context).height - _keyboard - _layout.topOpen;
      to = top(button) + button.size.height + AppSpacing.s16 - room;
      // With very large text not both fit, and the field goes first.
      final field = FocusManager.instance.primaryFocus?.context
          ?.findRenderObject();
      if (field != null && field.attached && _isIn(field, view)) {
        to = math.min(to, top(field) - AppSpacing.s16);
      }
    }
    to = math.max(0, to);
    if (to == _scroll.offset) return;
    if (AppMotion.reduced(context)) {
      _scroll.jumpTo(to);
    } else {
      unawaited(
        _scroll.animateTo(
          to,
          duration: AppMotion.standard,
          curve: AppLogin.liftCurve,
        ),
      );
    }
  });

  /// A field was opened. Without a keyboard on the screen it keeps itself in
  /// view, and the panel stays where the customer has put it.
  void _opened() {
    if (_typing) _reveal();
  }

  /// The other step begins at its top.
  void _toTop() {
    if (!_typing && _scroll.hasClients) _scroll.jumpTo(0);
  }

  static bool _isIn(RenderObject part, RenderObject view) {
    for (RenderObject? at = part; at != null; at = at.parent) {
      if (identical(at, view)) return true;
    }
    return false;
  }

  Future<void> _send() async {
    final vm = context.read<LoginViewModel>();
    final ok = await vm.sendOtp();
    if (!mounted) return;
    if (ok) return _toTop();
    if (vm.error case final error?) {
      showMessage(context, error);
    } else if (vm.numberShort) {
      AppHaptics.error();
    }
  }

  Future<void> _google() async {
    final vm = context.read<LoginViewModel>();
    final done = await vm.googleLogin();
    if (!mounted) return;
    if (vm.error case final error?) return showMessage(context, error);
    if (!done) return;
    if (vm.step == LoginStep.phone) return _toTop();
    Navigator.of(context).pop(true);
  }

  Future<void> _savePhone() async {
    final vm = context.read<LoginViewModel>();
    final ok = await vm.savePhone();
    if (!mounted) return;
    if (ok) return Navigator.of(context).pop(true);
    if (vm.error case final error?) {
      showMessage(context, error);
    } else if (vm.numberShort) {
      AppHaptics.error();
    }
  }

  Future<void> _leave() async {
    await context.read<LoginViewModel>().leave();
    if (mounted) _toTop();
  }

  void _changeNumber() {
    context.read<LoginViewModel>().changeNumber();
    _toTop();
  }

  Future<void> _verify() async {
    final vm = context.read<LoginViewModel>();
    final result = await vm.verifyOtp();
    if (!mounted) return;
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

  Future<void> _staffLogin() async {
    final vm = context.read<LoginViewModel>();
    final credentials = await askStaffLogin(context);
    if (credentials == null || !mounted) return;
    final success = await vm.staffPasswordLogin(
      credentials.login,
      credentials.password,
    );
    if (!mounted) return;
    if (success) {
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else if (vm.error != null) {
      showMessage(context, vm.error!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final at = _layout;
    final canClose = Navigator.of(context).canPop();
    final panel = _panel(context, at);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: AppPalette.transparent,
        systemNavigationBarColor: context.colors.surface,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        // Behind the keyboard, while it comes and goes.
        backgroundColor: context.colors.surface,
        body: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: screen.height,
              child: DecoratedBox(
                decoration: const BoxDecoration(gradient: AppLogin.ground),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: double.infinity,
                    height: AppSplash.skyHeight(screen),
                    child: const SplashSky(fades: false),
                  ),
                ),
              ),
            ),
            if (at.pictures)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: screen.height,
                child: AnimatedBuilder(
                  animation: _lift,
                  builder: (_, child) => Opacity(
                    opacity: 1 - _lift.value,
                    child: Transform.translate(
                      offset: Offset(0, -AppLogin.pictureRise * _lift.value),
                      child: child,
                    ),
                  ),
                  child: Selector<LoginViewModel, bool>(
                    selector: (_, vm) => vm.otpSent,
                    builder: (_, sent, _) => LoginPictures(
                      at: at,
                      sent: sent,
                      playing: _awake && !_typing,
                    ),
                  ),
                ),
              ),
            Positioned(
              top: at.bar - AppSize.minTap / 2,
              left: MediaQuery.viewPaddingOf(context).left,
              right: MediaQuery.viewPaddingOf(context).right,
              height: AppSize.minTap,
              child: LoginBar(
                onClose: canClose ? () => Navigator.pop(context) : null,
              ),
            ),
            AnimatedBuilder(
              animation: _lift,
              builder: (_, child) => Positioned(
                top: at.top + (at.topOpen - at.top) * _lift.value,
                left: at.left,
                width: at.width,
                bottom: 0,
                child: child!,
              ),
              child: panel,
            ),
          ],
        ),
      ),
    );
  }

  Widget _panel(BuildContext context, LoginLayout at) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: AppLogin.panelR,
      boxShadow: AppLogin.panelShadow,
    ),
    child: ClipRRect(
      borderRadius: AppLogin.panelR,
      child: SingleChildScrollView(
        controller: _scroll,
        child: ConstrainedBox(
          // As high as the panel is without the keyboard, so the terms stand at
          // the bottom of the screen when there is room, and do not come up
          // with the keyboard.
          constraints: BoxConstraints(
            minHeight: math.max(0, MediaQuery.sizeOf(context).height - at.top),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppLogin.side,
              AppLogin.panelTop,
              AppLogin.side,
              AppSpacing.s12 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            child: Consumer<LoginViewModel>(
              builder: (context, vm, _) => Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    // The steps have nothing in common.
                    key: ValueKey(vm.step),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: switch (vm.step) {
                      LoginStep.start => _startStep(context, vm),
                      LoginStep.code => _codeStep(context, vm),
                      LoginStep.phone => _phoneStep(context, vm),
                    },
                  ),
                  _foot(context, vm, at.width - 2 * AppLogin.side),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _heading(BuildContext context, String words) => Semantics(
    header: true,
    child: Text(words, style: AppLogin.heading(context.text)),
  );

  Widget _mainButton(
    BuildContext context,
    String label,
    VoidCallback? onPressed,
  ) => PrimaryButton(
    key: _button,
    label: label,
    height: AppLogin.control,
    radius: AppLogin.controlR,
    color: context.market.fill,
    labelStyle: AppLogin.button(context.text),
    onPressed: onPressed,
  );

  /// The mobile number, and under it [help] or what is wrong with it.
  List<Widget> _numberField(
    BuildContext context,
    LoginViewModel vm, {
    required String help,
    required VoidCallback onSubmitted,
  }) => [
    LoginField(
      label: 'Mobile number',
      before: '+91',
      hint: '98765 43210',
      controller: vm.phoneController,
      wrong: vm.numberShort,
      keyboard: TextInputType.phone,
      autofill: const [AutofillHints.telephoneNumberNational],
      formatters: const [MobileNumberFormatter()],
      onSubmitted: (_) => vm.busy ? null : onSubmitted(),
      onOpen: _opened,
    ),
    const SizedBox(height: AppLogin.labelGap),
    Semantics(
      // Read out when it turns red.
      liveRegion: vm.numberShort,
      child: Text(
        vm.numberShort ? 'Enter your 10-digit mobile number.' : help,
        style: vm.numberShort
            ? AppLogin.wrong(context.text, context.colors)
            : AppLogin.small(context.text),
      ),
    ),
    const SizedBox(height: AppLogin.fieldPad),
  ];

  List<Widget> _startStep(BuildContext context, LoginViewModel vm) => [
    // The last two words stay together, so none is alone on a line.
    _heading(context, 'Log in or create an account in\u00A0seconds.'),
    const SizedBox(height: AppSpacing.s16),
    if (vm.smsOn) ...[
      ..._numberField(
        context,
        vm,
        help:
            'We’ll text you a 6-digit code. New here? We’ll ask your name next.',
        onSubmitted: _send,
      ),
      _mainButton(
        context,
        vm.busy && !vm.googleBusy ? 'Sending…' : 'Get OTP',
        vm.busy ? null : _send,
      ),
    ],
    if (vm.googleOn) ...[
      if (vm.smsOn) const SizedBox(height: AppSpacing.s12),
      GoogleButton(busy: vm.googleBusy, onPressed: vm.busy ? null : _google),
      if (!vm.smsOn) ...[
        const SizedBox(height: AppLogin.testGap),
        Text(
          'New here? We’ll ask for your mobile number next.',
          style: AppLogin.small(context.text),
        ),
      ],
    ],
    const SizedBox(height: AppSpacing.s16),
    const LoginBenefitRow(
      AppGlyph.box,
      'Track orders, pickups and repairs live',
    ),
    const LoginBenefitRow(
      AppGlyph.bookmark,
      'Save quotes and come back to them',
    ),
    const LoginBenefitRow(AppGlyph.rupee, 'Get paid to your saved UPI ID'),
  ];

  List<Widget> _codeStep(BuildContext context, LoginViewModel vm) => [
    _heading(context, 'Enter the 6-digit code'),
    const SizedBox(height: AppLogin.sentGap),
    Text.rich(
      TextSpan(
        text: 'We sent it to ',
        style: AppLogin.sent(context.text),
        children: [
          TextSpan(
            text: '+91 ${mobileWords(vm.phone)}',
            style: AppLogin.sentTo(context.text),
          ),
        ],
      ),
    ),
    const SizedBox(height: AppLogin.stepGap),
    LoginCodeField(controller: vm.codeController, onOpen: _opened),
    if (vm.devCode != null)
      Container(
        margin: const EdgeInsets.only(top: AppLogin.testGap),
        padding: AppLogin.testPad,
        decoration: BoxDecoration(
          color: context.colors.accentWash,
          borderRadius: AppLogin.tileR,
        ),
        child: Text(
          'Test mode · your code is ${vm.devCode}',
          style: AppLogin.small(context.text),
        ),
      ),
    const SizedBox(height: AppLogin.stepGap),
    LoginField(
      label: 'Your name',
      labelRest: '(new customers)',
      controller: vm.nameController,
      autofill: const [AutofillHints.name],
      capitals: TextCapitalization.words,
      action: TextInputAction.done,
      onOpen: _opened,
    ),
    const SizedBox(height: AppLogin.stepGap),
    _mainButton(
      context,
      vm.busy ? 'Verifying…' : 'Verify & continue',
      vm.busy ? null : _verify,
    ),
    const SizedBox(height: AppSpacing.s4),
    LoginLink(
      'Change number',
      style: AppLogin.quietButton(
        context.text,
      ).copyWith(color: AppLogin.change(context.colors)),
      onPressed: vm.busy ? null : _changeNumber,
    ),
  ];

  List<Widget> _phoneStep(BuildContext context, LoginViewModel vm) => [
    _heading(context, 'Add your mobile\u00A0number'),
    const SizedBox(height: AppSpacing.s16),
    ..._numberField(
      context,
      vm,
      help: 'We call this number about your orders, pickups and repairs.',
      onSubmitted: _savePhone,
    ),
    _mainButton(
      context,
      vm.busy ? 'Saving…' : 'Save & continue',
      vm.busy ? null : _savePhone,
    ),
    const SizedBox(height: AppSpacing.s4),
    LoginLink(
      'Use another account',
      style: AppLogin.quietButton(
        context.text,
      ).copyWith(color: AppLogin.change(context.colors)),
      onPressed: vm.busy ? null : _leave,
    ),
  ];

  static const _termsStart = 'By continuing you agree to the iCON ';
  static const _terms = '${_termsStart}Terms and Privacy policy.';

  Widget _foot(BuildContext context, LoginViewModel vm, double width) {
    final style = AppLogin.small(context.text);
    final color = AppLogin.change(context.colors);
    final link = TextStyle(
      color: color,
      decoration: TextDecoration.underline,
      decorationColor: color,
    );
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s24),
      child: Column(
        children: [
          SizedBox(
            width: evenWidth(
              context,
              _terms,
              style,
              width: math.min(width, AppLogin.termsMost),
            ),
            child: Text.rich(
              TextSpan(
                text: _termsStart,
                children: [
                  TextSpan(text: 'Terms', style: link, recognizer: _openTerms),
                  const TextSpan(text: ' and '),
                  TextSpan(
                    text: 'Privacy policy',
                    style: link,
                    recognizer: _openPrivacy,
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
              textAlign: TextAlign.center,
              style: style,
            ),
          ),
          if (vm.step != LoginStep.phone)
            LoginLink(
              'Staff login',
              icon: AppGlyph.lock,
              style: AppLogin.staff(context.text),
              onPressed: vm.busy ? null : _staffLogin,
            ),
        ],
      ),
    );
  }
}
