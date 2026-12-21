import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../widgets/register_business_step.dart';
import '../widgets/register_details_step.dart';
import '../widgets/register_kyc_step.dart';

/// Vendor registration wizard: Business check, Shop & owner details, KYC, then success.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  static const List<String> _labels = <String>['Business check', 'Shop & owner details', 'KYC'];

  int _step = 0;
  bool _submitting = false;
  bool _done = false;

  void _go(int s) => setState(() => _step = s);

  Future<void> _submit() async {
    setState(() => _submitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _done = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Vendor Registration'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.login),
        ),
      ),
      body: _done
          ? _success()
          : Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _header(),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [BoxShadow(color: Color(0x140F172A), blurRadius: 20, offset: Offset(0, 6))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Visibility(
                              visible: _step == 0,
                              maintainState: true,
                              child: RegisterBusinessStep(onNext: () => _go(1)),
                            ),
                            Visibility(
                              visible: _step == 1,
                              maintainState: true,
                              child: RegisterDetailsStep(onNext: () => _go(2), onBack: () => _go(0)),
                            ),
                            Visibility(
                              visible: _step == 2,
                              maintainState: true,
                              child: RegisterKycStep(onSubmit: _submit, onBack: () => _go(1)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (_submitting)
                  Container(
                    color: Colors.white.withOpacity(0.85),
                    alignment: Alignment.center,
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: AppColors.primary),
                        SizedBox(height: 14),
                        Text('Submitting registration...',
                            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _header() {
    final children = <Widget>[];
    for (var i = 0; i < _labels.length; i++) {
      final active = i == _step;
      final done = i < _step;
      final color = (active || done) ? AppColors.primary : AppColors.border;
      children.add(
        Expanded(
          child: Column(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: (active || done) ? AppColors.primary : Colors.white,
                child: done
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : Text('${i + 1}',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: active ? Colors.white : AppColors.textMuted)),
              ),
              const SizedBox(height: 6),
              Text(_labels[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                      color: active ? AppColors.slate900 : AppColors.textMuted)),
            ],
          ),
        ),
      );
      if (i < _labels.length - 1) {
        children.add(Container(width: 24, height: 2, margin: const EdgeInsets.only(bottom: 22), color: color));
      }
    }
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHeader),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _success() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(color: Color(0xFFDCFCE7), shape: BoxShape.circle),
              child: const Icon(Icons.check_circle, size: 52, color: AppColors.success),
            ),
            const SizedBox(height: 20),
            const Text('Registration submitted',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.slate900)),
            const SizedBox(height: 10),
            const Text(
              'Your details are waiting for admin approval. We will notify you once your shop is approved. This usually takes 1-2 working days.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.5, color: AppColors.slate500),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(onPressed: () => context.go(AppRoutes.login), child: const Text('Back to login')),
            ),
          ],
        ),
      ),
    );
  }
}
