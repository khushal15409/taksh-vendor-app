import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../bloc/load_cubit.dart';

/// What a [LoadCubit] loaded, with pull to refresh; before that a spinner, or the reason and a retry.
class LoadView<T> extends StatelessWidget {
  const LoadView({super.key, required this.builder});

  /// Must build something that scrolls.
  final Widget Function(BuildContext context, T data) builder;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LoadCubit<T>, LoadState<T>>(
      // A failed refresh keeps what is on screen and only says so.
      listenWhen: (_, s) => s.error != null && s.data != null,
      listener: (context, s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.error!))),
      builder: (context, s) {
        final load = context.read<LoadCubit<T>>().load;
        final data = s.data;
        if (data == null) return TkLoadOrRetry(error: s.error, onRetry: load);
        return RefreshIndicator(color: AppColors.primary, onRefresh: load, child: builder(context, data));
      },
    );
  }
}
