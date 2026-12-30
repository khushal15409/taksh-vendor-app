import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/indian_states.dart';
import '../bloc/registration_cubit.dart';
import '../bloc/registration_state.dart';
import 'business_check_form.dart';
import 'registration_form_model.dart';

/// Step 1: GST / non-GST business check (GSTIN, or PAN + EID), checked on the server.
/// What it checks is filled into step 2 and locked there.
class RegisterBusinessStep extends StatelessWidget {
  const RegisterBusinessStep({super.key, required this.model, required this.onNext});

  final RegistrationFormModel model;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RegistrationCubit, RegistrationState>(
      buildWhen: (p, c) => p.check != c.check || p.checking != c.checking || p.states != c.states,
      builder: (context, state) {
        final cubit = context.read<RegistrationCubit>();
        final check = state.check;
        return BusinessCheckForm(
          checking: state.checking,
          states: state.states.isNotEmpty ? state.states : kIndianStates,
          onGst: cubit.checkGst,
          onNonGst: cubit.checkNonGst,
          passed: check == null
              ? null
              : Column(
                  children: [
                    BusinessCheckCard(
                      check: check,
                      lockedIn: 'in step 2',
                      onChange: () {
                        model.clearCheck();
                        cubit.clearCheck();
                      },
                    ),
                    const SizedBox(height: 16),
                    SizedBox(width: double.infinity, child: ElevatedButton(onPressed: onNext, child: const Text('Continue to details'))),
                  ],
                ),
        );
      },
    );
  }
}
