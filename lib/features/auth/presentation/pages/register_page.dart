import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../bloc/registration_cubit.dart';
import '../bloc/registration_state.dart';
import '../widgets/registration_form_model.dart';
import '../widgets/register_business_step.dart';
import '../widgets/register_details_step.dart';
import '../widgets/register_kyc_step.dart';

/// Vendor registration wizard: Business check, Shop & owner details, KYC, then success.
/// Same steps and checks as the vendor web panel's "Register as Vendor"; the vendor then waits for admin approval.
class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RegistrationCubit>(
      create: (_) => sl<RegistrationCubit>()..loadStates(),
      child: const _RegisterView(),
    );
  }
}

class _RegisterView extends StatefulWidget {
  const _RegisterView();

  @override
  State<_RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<_RegisterView> {
  static const List<String> _labels = <String>['Business check', 'Shop & owner details', 'KYC'];

  final _model = RegistrationFormModel();
  final _scroll = ScrollController();
  int _step = 0;

  @override
  void dispose() {
    _scroll.dispose();
    _model.dispose();
    super.dispose();
  }

  void _go(int s) {
    setState(() => _step = s);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _submit() {
    final cubit = context.read<RegistrationCubit>();
    final check = cubit.state.check;
    if (check == null) {
      _go(0); // step 1 has not been passed
      return;
    }
    cubit.submit(_model.build(check, panVerified: cubit.state.pan.verified, bankVerified: cubit.state.bank.verified));
  }

  /// Step 1 passing fills and locks step 2; "Change" unlocks it (see RegistrationFormModel).
  void _onState(BuildContext context, RegistrationState state) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    final text = state.error;
    if (text != null) {
      // The server named the fields it refused: say so, and go to the step that has the first one.
      final fields = state.fieldErrors;
      final body = fields.isEmpty ? text : fields.values.take(4).join('\n');
      messenger.showSnackBar(
        SnackBar(
          content: Text(fields.length > 1 ? '${fields.length} fields need your attention.\n$body' : body),
          backgroundColor: AppColors.danger,
          duration: const Duration(seconds: 6),
        ),
      );
      if (fields.isNotEmpty) {
        final steps = fields.keys.map(RegistrationFormModel.stepFor).toList()..sort();
        _go(steps.first);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<RegistrationCubit, RegistrationState>(
          listenWhen: (p, c) => p.noticeId != c.noticeId,
          listener: _onState,
        ),
        BlocListener<RegistrationCubit, RegistrationState>(
          listenWhen: (p, c) => p.check != c.check,
          listener: (_, state) {
            final check = state.check;
            if (check != null) _model.applyCheck(check);
          },
        ),
      ],
      child: BlocBuilder<RegistrationCubit, RegistrationState>(
        buildWhen: (p, c) => p.submitting != c.submitting || p.submitted != c.submitted,
        builder: (context, state) => _scaffold(state),
      ),
    );
  }

  Widget _scaffold(RegistrationState state) {
    final submitting = state.submitting;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Vendor Registration'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.login),
        ),
      ),
      body: state.submitted
          ? _success(state.successMessage)
          : Stack(
              children: [
                SingleChildScrollView(
                  controller: _scroll,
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
                              child: RegisterBusinessStep(model: _model, onNext: () => _go(1)),
                            ),
                            Visibility(
                              visible: _step == 1,
                              maintainState: true,
                              child: RegisterDetailsStep(model: _model, onNext: () => _go(2), onBack: () => _go(0)),
                            ),
                            Visibility(
                              visible: _step == 2,
                              maintainState: true,
                              child: RegisterKycStep(model: _model, onSubmit: _submit, onBack: () => _go(1)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (submitting)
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
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : AppColors.textMuted)),
              ),
              const SizedBox(height: 6),
              Text(_labels[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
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

  Widget _success(String? serverMessage) {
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
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.slate900)),
            const SizedBox(height: 10),
            Text(
              '${serverMessage ?? 'Vendor registration successful. Waiting for admin approval.'}\n\nOnce your shop is approved you can log in with your mobile number.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.slate500),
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
