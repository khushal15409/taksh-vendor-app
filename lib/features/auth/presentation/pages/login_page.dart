import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../widgets/auth_field.dart';

/// Vendor and Salesman login (two tabs, as on the web panel): choose Mobile / Email, enter it, then a 4-digit OTP.
/// Talks to the backend through [AuthBloc]; the router moves to that person's dashboard once signed in.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _otp = TextEditingController();
  final _contactKey = GlobalKey<FormState>();
  final _otpKey = GlobalKey<FormState>();

  bool _salesman = false; // the Salesman tab
  bool _useEmail = false;
  bool _otpStep = false;
  bool _remember = false;
  bool _busy = false;
  int _seconds = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _mobile.dispose();
    _email.dispose();
    _otp.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _seconds = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_seconds <= 1) {
        t.cancel();
        setState(() => _seconds = 0);
      } else {
        setState(() => _seconds -= 1);
      }
    });
  }

  String get _contact => _useEmail ? _email.text.trim() : _mobile.text.trim();

  void _requestOtp() {
    context.read<AuthBloc>().add(AuthOtpRequested(contact: _contact, isEmail: _useEmail, isSalesman: _salesman));
  }

  void _sendOtp() {
    if (_busy || !(_contactKey.currentState?.validate() ?? false)) return;
    _requestOtp();
  }

  void _resend() {
    if (_busy || _seconds > 0) return;
    _requestOtp();
  }

  void _verify() {
    if (_busy || !(_otpKey.currentState?.validate() ?? false)) return;
    context.read<AuthBloc>().add(
          AuthOtpSubmitted(
            contact: _contact,
            isEmail: _useEmail,
            otp: _otp.text.trim(),
            isSalesman: _salesman,
          ),
        );
  }

  /// Back to the first step (also clears the bloc's "code sent" flag).
  void _backToContact({bool switchMethod = false}) {
    _timer?.cancel();
    context.read<AuthBloc>().add(const AuthOtpReset());
    setState(() {
      if (switchMethod) _useEmail = !_useEmail;
      _otpStep = false;
      _otp.clear();
      _seconds = 0;
    });
  }

  /// Vendor / Salesman. A code already asked for belongs to the other tab, so start again.
  void _selectTab(bool salesman) {
    if (_busy || salesman == _salesman) return;
    _backToContact();
    setState(() => _salesman = salesman);
  }

  void _onNotice(BuildContext context, AuthState state) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    if (state.error != null) {
      messenger.showSnackBar(SnackBar(content: Text(state.error!), backgroundColor: AppColors.danger));
      return;
    }
    if (state.message != null) {
      // The code was sent (or sent again): show the OTP step and restart the resend timer.
      setState(() => _otpStep = true);
      _startTimer();
      messenger.showSnackBar(SnackBar(content: Text(state.message!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (p, c) => p.noticeId != c.noticeId,
      listener: _onNotice,
      child: BlocBuilder<AuthBloc, AuthState>(
        buildWhen: (p, c) => p.busy != c.busy,
        builder: (context, state) {
          _busy = state.busy;
          return _buildScaffold();
        },
      ),
    );
  }

  Widget _buildScaffold() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  Image.asset('assets/images/logo.png', height: 44),
                  const SizedBox(height: 8),
                  const Text(
                    'All in one Ecommerce, Logistics & Services',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Column(
                      children: [
                        Row(children: [_tab('Vendor', false), _tab('Salesman', true)]),
                        const SizedBox(height: 20),
                        _otpStep ? _buildOtpStep() : _buildContactStep(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContactStep() {
    return Form(
      key: _contactKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_salesman ? 'Salesman Login' : 'Vendor Login',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.slate900)),
          const SizedBox(height: 6),
          const Text('Choose how you want your code, then enter it on the next screen',
              style: TextStyle(fontSize: 13, color: AppColors.slate500, height: 1.5)),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: _methodButton('Mobile', Icons.phone_android, !_useEmail, () => setState(() => _useEmail = false))),
              const SizedBox(width: 10),
              Expanded(child: _methodButton('Email', Icons.mail_outline, _useEmail, () => setState(() => _useEmail = true))),
            ],
          ),
          const SizedBox(height: 18),
          if (!_useEmail)
            AuthField(
              label: 'Mobile Number',
              controller: _mobile,
              hint: 'Enter 10-digit mobile number',
              keyboardType: TextInputType.phone,
              digitsOnly: true,
              maxLength: 10,
              prefixText: '+91  ',
              validator: (v) {
                final t = (v ?? '').trim();
                if (t.isEmpty) return 'Enter your mobile number';
                if (t.length != 10) return 'Mobile number must be 10 digits';
                return null;
              },
            )
          else
            AuthField(
              label: 'Email',
              controller: _email,
              hint: 'Your registered email',
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                final t = (v ?? '').trim();
                if (t.isEmpty) return 'Enter your registered email';
                if (!t.contains('@') || !t.contains('.')) return 'Enter a valid email address';
                return null;
              },
            ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(onPressed: _busy ? null : _sendOtp, child: _label('Send OTP')),
          ),
          // Salesmen do not sign up here: admin makes their account.
          if (!_salesman) ...[const SizedBox(height: 18), _registerLink()],
        ],
      ),
    );
  }

  Widget _buildOtpStep() {
    final target = _useEmail ? _email.text.trim() : '+91 ${_mobile.text.trim()}';
    return Form(
      key: _otpKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Verify OTP',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.slate900)),
          const SizedBox(height: 6),
          Text('Enter the 4-digit code sent to $target',
              style: const TextStyle(fontSize: 13, color: AppColors.slate500, height: 1.5)),
          const SizedBox(height: 18),
          AuthField(
            label: 'Enter OTP',
            controller: _otp,
            hint: '• • • •',
            keyboardType: TextInputType.number,
            digitsOnly: true,
            maxLength: 4,
            textAlign: TextAlign.center,
            validator: (v) => (v ?? '').trim().length == 4 ? null : 'Enter the 4-digit OTP',
          ),
          SizedBox(
            width: double.infinity, // on a narrow phone the second one goes below
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 10,
              children: [
                _seconds > 0
                    ? Text('Resend OTP in 00:${_seconds.toString().padLeft(2, '0')}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted))
                    : GestureDetector(
                        onTap: _resend,
                        child: const Text('Resend OTP',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                      ),
                GestureDetector(
                  onTap: _busy ? null : () => _backToContact(switchMethod: true),
                  child: Text(_useEmail ? 'Send OTP to mobile instead' : 'Send OTP to email instead',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.slate700)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: _remember,
                  activeColor: AppColors.primary,
                  onChanged: (v) => setState(() => _remember = v ?? false),
                ),
              ),
              const SizedBox(width: 8),
              const Text('Remember me', style: TextStyle(fontSize: 13, color: AppColors.slate700)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(onPressed: _busy ? null : _verify, child: _label('Login')),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _busy ? null : _backToContact,
              child: Text(_useEmail ? 'Change Email' : 'Change Mobile Number'),
            ),
          ),
        ],
      ),
    );
  }

  /// Button text, or a small spinner while a request is running.
  Widget _label(String text) => _busy
      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
      : Text(text);

  Widget _tab(String label, bool salesman) {
    final on = _salesman == salesman;
    return Expanded(
      child: Semantics(
        selected: on,
        button: true,
        child: InkWell(
          onTap: () => _selectTab(salesman),
          child: Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? AppColors.primarySoft : null,
              border: Border(
                bottom: BorderSide(color: on ? AppColors.primary : AppColors.borderSoft, width: on ? 3 : 2),
              ),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: on ? AppColors.primaryDark : AppColors.slate500)),
          ),
        ),
      ),
    );
  }

  Widget _methodButton(String label, IconData icon, bool on, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: on ? AppColors.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? AppColors.primary : AppColors.borderSoft, width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: on ? AppColors.primary : AppColors.slate500),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700, color: on ? AppColors.primaryDark : AppColors.slate500)),
          ],
        ),
      ),
    );
  }

  Widget _registerLink() {
    return Center(
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('New vendor? ', style: TextStyle(fontSize: 14, color: AppColors.slate500)),
          GestureDetector(
            onTap: () => context.push(AppRoutes.register),
            child: const Text('Register here',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary)),
          ),
        ],
      ),
    );
  }
}
