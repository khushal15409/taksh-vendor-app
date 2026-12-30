import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/provider_repository.dart';
import '../bloc/load_cubit.dart';
import '../widgets/load_view.dart';
import '../widgets/provider_bits.dart';
import '../widgets/shop_bits.dart';

/// One service provider with their services, areas, bank and KYC (web: salesman/service-providers/show).
class ProviderPage extends StatelessWidget {
  const ProviderPage({super.key, required this.providerId});
  final String providerId;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => sl<LoadCubit<ServiceProviderDetail>>(param1: providerId)..load(),
        child: TkScaffold(
          title: 'Service Provider Details',
          route: AppRoutes.salesmanProviders,
          isRoot: false,
          body: LoadView<ServiceProviderDetail>(builder: (context, d) => _Details(d)),
        ),
      );
}

class _Details extends StatefulWidget {
  const _Details(this.detail);
  final ServiceProviderDetail detail;

  @override
  State<_Details> createState() => _DetailsState();
}

class _DetailsState extends State<_Details> {
  bool _deleting = false;

  ServiceProviderDetail get d => widget.detail;
  ServiceProvider get p => d.provider;

  Future<void> _delete() async {
    if (!await confirmDelete(context, p.name)) return;
    setState(() => _deleting = true);
    final r = await sl<ProviderRepository>().delete(p.id);
    if (!mounted) return;
    setState(() => _deleting = false);
    say(context, r.fold((f) => f.message, (m) => m));
    if (r.isRight()) context.canPop() ? context.pop() : context.go(AppRoutes.salesmanProviders);
  }

  @override
  Widget build(BuildContext context) {
    final cards = [_summary(), _information(), _address(), _services(), _areas(), _bank(), _verification(), _documents(), _account()];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [for (final c in cards) Padding(padding: const EdgeInsets.only(bottom: 12), child: c)],
    );
  }

  Widget _card(String title, List<Widget> children, {Widget? trailing}) => TkCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [TkSectionTitle(title, trailing: trailing), ...children]),
      );

  Widget _row(String label, String value, {Widget? child}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 118, child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.slate500))),
            Expanded(
              child: child == null
                  ? Text(value.isEmpty ? '—' : value,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate900))
                  : Align(alignment: Alignment.centerLeft, child: child),
            ),
          ],
        ),
      );

  Widget _none(String text) => Text(text, style: const TextStyle(fontSize: 13, color: AppColors.slate500));

  Widget _view(Object document) => InkWell(
        onTap: () => openProviderFile(context, p.id, document),
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: Text('View Document', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.primary)),
        ),
      );

  Widget _status() => TkBadge(p.active ? 'Active' : 'Inactive', color: p.active ? AppColors.successDeep : AppColors.slate500);

  Widget _summary() => TkCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProviderPhoto(p, size: 60),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                      const SizedBox(height: 2),
                      Text(['Provider ID #${p.id}', if (p.business.isNotEmpty) p.business].join(' · '),
                          style: const TextStyle(fontSize: 12.5, color: AppColors.slate500)),
                      const SizedBox(height: 8),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        TkBadge('Verification: ${p.verification.label}', color: p.verification.color),
                        _status(),
                      ]),
                      const SizedBox(height: 8),
                      Text('Member since ${p.createdOn.isEmpty ? '—' : p.createdOn}',
                          style: const TextStyle(fontSize: 12.5, color: AppColors.slate500)),
                    ],
                  ),
                ),
              ],
            ),
            if (p.verification == ProviderVerification.rejected && d.rejectionReason.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.dangerSoft, borderRadius: BorderRadius.circular(12)),
                child: Text('Admin rejected this provider: ${d.rejectionReason}',
                    style: TextStyle(fontSize: 13, height: 1.4, color: ProviderVerification.rejected.color)),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: const BorderSide(color: AppColors.danger)),
                    onPressed: _deleting ? null : _delete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _deleting
                        ? null
                        : () => openThenReload<ServiceProviderDetail>(context, AppRoutes.salesmanProviderEditOf(p.id)),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _information() => _card('Provider Information', [
        _row('Name', p.name),
        _row('Mobile', p.mobile),
        _row('Email', d.email),
        _row('Business Name', p.business),
        _row('Bio', d.bio),
      ]);

  Widget _address() => _card('Address & Location', [
        _row('Address', d.address),
        _row('City', d.city),
        _row('State', d.state),
        _row('Pincode', p.pincode),
      ]);

  Widget _services() => _card('Services', trailing: TkBadge('${d.services.length}', color: AppColors.primaryDark), [
        if (d.services.isEmpty) _none('No services assigned.'),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final s in d.services)
            TkBadge(s.active ? s.name : '${s.name} (inactive)', color: s.active ? AppColors.primaryDark : AppColors.slate500),
        ]),
      ]);

  Widget _areas() => _card('Service Areas', [
        if (d.areas.isEmpty) _none('No service areas mapped.'),
        for (final a in d.areas) ...[
          Text(a.service, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.slate700)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [for (final pin in a.pincodes) TkBadge(pin)]),
          if (a != d.areas.last) const SizedBox(height: 14),
        ],
      ]);

  Widget _bank() {
    final b = d.bank;
    return _card('Bank Details', [
      if (b == null)
        _none('No bank details.')
      else ...[
        _row('Account Holder', b.holder),
        _row('Bank', b.bank),
        _row('Account', b.number),
        _row('IFSC', b.ifsc),
        _row('Proof', '', child: b.hasProof ? _view('bank') : null),
        _row('Verification', '',
            child: b.verified
                ? const TkBadge('Verified', color: AppColors.successDeep)
                : TkBadge('Not verified', color: ProviderVerification.pending.color)),
      ],
    ]);
  }

  Widget _verification() => _card('Verification', [
        _row('Verification', '', child: VerificationBadge(p.verification)),
        _row('Account Status', p.active ? 'Active' : 'Inactive'),
        if (d.rejectionReason.isNotEmpty) _row('Rejection Reason', d.rejectionReason),
        _none('Admin reviews the KYC and approves or rejects the provider.'),
      ]);

  Widget _documents() => _card('KYC Documents', [
        for (final doc in d.documents) ...[
          if (doc != d.documents.first) const Divider(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(doc.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate900)),
              ),
              DocumentBadge(doc.status),
            ],
          ),
          if (doc.number.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 2), child: _none(doc.number)),
          if (doc.hasFile) _view(doc.id!),
          if (doc.reason.isNotEmpty)
            Text('Reason: ${doc.reason}', style: TextStyle(fontSize: 13, color: ProviderVerification.rejected.color)),
        ],
      ]);

  Widget _account() => _card('Account Information', [_row('Created', d.createdAt), _row('Last Updated', d.updatedAt)]);
}
