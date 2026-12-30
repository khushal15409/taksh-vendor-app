import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../bloc/unread_cubit.dart';

/// Builds with the number of unread notifications, asked again each time a page with the bottom bar opens
/// (the web panel counts them on every page too).
class UnreadCount extends StatefulWidget {
  const UnreadCount({super.key, required this.builder});
  final Widget Function(int unread) builder;

  @override
  State<UnreadCount> createState() => _UnreadCountState();
}

class _UnreadCountState extends State<UnreadCount> {
  final UnreadCubit? _cubit = sl.isRegistered<UnreadCubit>() ? sl<UnreadCubit>() : null;

  @override
  void initState() {
    super.initState();
    _cubit?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) return widget.builder(0);
    return BlocBuilder<UnreadCubit, int>(bloc: cubit, builder: (_, unread) => widget.builder(unread));
  }
}
