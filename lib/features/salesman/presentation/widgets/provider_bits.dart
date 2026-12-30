import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/provider_repository.dart';
import 'shop_bits.dart';

const _green = Color(0xFF15803D);
const _amber = Color(0xFFB45309);
const _red = Color(0xFFB91C1C);

extension ProviderVerificationLook on ProviderVerification {
  Color get color => switch (this) {
        ProviderVerification.pending => _amber,
        ProviderVerification.verified => _green,
        ProviderVerification.rejected => _red,
      };
}

class VerificationBadge extends StatelessWidget {
  const VerificationBadge(this.verification, {super.key});
  final ProviderVerification verification;

  @override
  Widget build(BuildContext context) => TkBadge(verification.label, color: verification.color);
}

/// Where one document stands: 'Approved', 'Rejected', 'Pending' or 'Not uploaded'.
class DocumentBadge extends StatelessWidget {
  const DocumentBadge(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) => switch (status) {
        '' => const TkBadge('Not uploaded'),
        'approved' => const TkBadge('Approved', color: _green),
        'rejected' => const TkBadge('Rejected', color: _red),
        _ => const TkBadge('Pending', color: _amber),
      };
}

/// The provider's photo, or their first letter.
class ProviderPhoto extends StatelessWidget {
  const ProviderPhoto(this.provider, {super.key, this.size = 44});
  final ServiceProvider provider;
  final double size;

  @override
  Widget build(BuildContext context) {
    final letter = FittedBox(child: ShopInitial(provider.name));
    return SizedBox.square(
      dimension: size,
      child: provider.image.isEmpty
          ? letter
          : ClipOval(
              child: CachedNetworkImage(
                imageUrl: provider.image,
                fit: BoxFit.cover,
                placeholder: (_, __) => letter,
                errorWidget: (_, __, ___) => letter,
              ),
            ),
    );
  }
}

void say(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

Future<bool> confirm(BuildContext context, {required String title, required String yes, String? text, bool danger = false}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: text == null ? null : Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(yes, style: TextStyle(color: danger ? AppColors.danger : AppColors.primary)),
          ),
        ],
      ),
    ) ??
    false;

Future<bool> confirmDelete(BuildContext context, String name) =>
    confirm(context, title: 'Delete "$name"?', text: 'This cannot be undone.', yes: 'Delete', danger: true);

/// Opens a private file (a document's id, or 'bank') in the phone's own viewer.
Future<void> openProviderFile(BuildContext context, int providerId, Object document) async {
  final link = await sl<ProviderRepository>().fileLink(providerId, document);
  final error = await link.fold((f) async => f.message, (url) async {
    try {
      if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) return null;
    } catch (_) {}
    return 'Could not open that.';
  });
  if (error != null && context.mounted) say(context, error);
}
