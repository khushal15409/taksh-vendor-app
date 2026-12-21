import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../widgets/auth_field.dart';

/// Vendor login: choose Mobile / Email, enter it, then a 4-digit OTP.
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

  bool _useEmail = false;
  bool _otpStep = false;
  bool _remember = false;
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

  void _sendOtp() {
    if (!(_contactKey.currentState?.validate() ?? false)) return;
    setState(() => _otpStep = true);
    _startTimer();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_useEmail ? 'OTP sent to your email.' : 'OTP sent to your mobile number.')),
    );
  }

  void _resend() {
    if (_seconds > 0) return;
    _startTimer();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('OTP sent again.')));
  }

  void _verify() {
    if (!(_otpKey.currentState?.validate() ?? false)) return;
    context.go(AppRoutes.dashboard);
  }

  @override
  Widget build(BuildContext context) {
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
                      boxShadow: const [BoxShadow(color: Color(0x140F172A), blurRadius: 24, offset: Offset(0, 8))],
                    ),
                    child: _otpStep ? _buildOtpStep() : _buildContactStep(),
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
          const Text('Vendor Login',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.slate900)),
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
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _sendOtp, child: const Text('Send OTP'))),
          const SizedBox(height: 18),
          _registerLink(),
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
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.slate900)),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                onTap: () {
                  setState(() {
                    _useEmail = !_useEmail;
                    _otpStep = false;
                  });
                },
                child: Text(_useEmail ? 'Send OTP to mobile instead' : 'Send OTP to email instead',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.slate700)),
              ),
            ],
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
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _verify, child: const Text('Login'))),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                _timer?.cancel();
                setState(() {
                  _otpStep = false;
                  _otp.clear();
                });
              },
              child: Text(_useEmail ? 'Change Email' : 'Change Mobile Number'),
            ),
          ),
        ],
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
