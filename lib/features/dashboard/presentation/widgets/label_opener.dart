import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injector.dart';
import '../../data/repositories/orders_repository.dart';

/// Opens the shipping label (PDF) of a standard order in the phone's browser / PDF viewer.
/// Returns an error message, or null when it opened.
Future<String?> openOrderLabel(Object orderId) async {
  final r = await sl<OrdersRepository>().labelLink(orderId);
  final failure = r.fold((f) => f.message, (_) => null);
  if (failure != null) return failure;
  final url = r.getOrElse(() => '');
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  return ok ? null : 'Could not open the label.';
}

/// [openOrderLabel] with a snackbar for failures.
Future<void> printLabelWithToast(BuildContext context, Object orderId) async {
  final messenger = ScaffoldMessenger.of(context);
  final err = await openOrderLabel(orderId);
  if (err != null) messenger.showSnackBar(SnackBar(content: Text(err)));
}
