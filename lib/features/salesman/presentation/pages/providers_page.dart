import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/provider_repository.dart';
import '../bloc/providers_cubit.dart';
import '../widgets/provider_bits.dart';
import '../widgets/provider_filter_sheet.dart';

/// The service providers this salesman added (web: salesman/service-providers).
class ProvidersPage extends StatelessWidget {
  const ProvidersPage({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => sl<ProvidersCubit>()..refresh(), child: const _ProvidersView());
}

class _ProvidersView extends StatefulWidget {
  const _ProvidersView();

  @override
  State<_ProvidersView> createState() => _ProvidersViewState();
}

class _ProvidersViewState extends State<_ProvidersView> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  late final ProvidersCubit _cubit = context.read<ProvidersCubit>();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) _cubit.loadMore();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Opens a page over the list, and lists again on the way back.
  Future<void> _open(String route) async {
    await context.push(route);
    if (mounted) await _cubit.refresh();
  }

  /// A saved form goes on to the provider, as on the web.
  Future<void> _openForm(String route) async {
    final id = await context.push<int>(route);
    if (!mounted) return;
    id == null ? await _cubit.refresh() : await _open(AppRoutes.salesmanProviderOf(id));
  }

  Future<void> _filter() async {
    final f = await showProviderFilterSheet(context, _cubit.state.filter, _cubit.state.services);
    // The search may have changed since; the typed text counts.
    if (f != null && mounted) await _cubit.show(f.withSearch(_search.text.trim()));
  }

  void _clear() {
    _search.clear();
    _cubit.show(const ProviderFilter());
  }

  Future<void> _toggle(ServiceProvider p) async {
    final word = p.active ? 'Deactivate' : 'Activate';
    if (!await confirm(context, title: '$word "${p.name}"?', yes: word)) return;
    final message = await _cubit.setActive(p, active: !p.active);
    if (mounted) say(context, message);
  }

  Future<void> _delete(ServiceProvider p) async {
    if (!await confirmDelete(context, p.name)) return;
    final message = await _cubit.delete(p);
    if (mounted) say(context, message);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProvidersCubit, ProvidersState>(
      // With rows on screen a failed load only says so.
      listenWhen: (_, s) => s.error != null && s.items.isNotEmpty,
      listener: (context, s) => say(context, s.error!),
      builder: (context, s) => TkScaffold(
        title: 'Service Providers',
        route: AppRoutes.salesmanProviders,
        actions: [
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 14)),
            onPressed: () => _openForm(AppRoutes.salesmanProviderAdd),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add'),
          ),
        ],
        body: s.items.isEmpty && s.error != null
            ? TkLoadOrRetry(error: s.error, onRetry: _cubit.refresh)
            : RefreshIndicator(color: AppColors.primary, onRefresh: _cubit.refresh, child: _list(s)),
      ),
    );
  }

  Widget _list(ProvidersState s) {
    final first = s.items.isEmpty && s.loading;
    return ListView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      children: [
        Text(first ? 'Providers you added. Admin verifies their KYC' : 'Providers you added (${s.total}). Admin verifies their KYC',
            style: const TextStyle(fontSize: 13, color: AppColors.slate500)),
        const SizedBox(height: 10),
        TkSearchBar(
          controller: _search,
          hint: 'Search name, mobile, email or pincode',
          onChanged: _cubit.search,
          filterActive: s.filter.hasChoice,
          onFilter: _filter,
        ),
        if (s.filter.hasChoice) _chosen(s),
        const SizedBox(height: 12),
        if (first)
          const Padding(padding: EdgeInsets.only(top: 60), child: Center(child: CircularProgressIndicator(color: AppColors.primary)))
        else if (s.items.isEmpty)
          _empty(s.filter.isEmpty),
        for (final p in s.items) _card(p, busy: s.busy.contains(p.id)),
        if (s.loadingMore)
          const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: AppColors.primary)))
        else if (s.hasMore)
          Center(child: TextButton(onPressed: _cubit.loadMore, child: const Text('Load more'))),
      ],
    );
  }

  /// What the list is narrowed to, and the way out.
  Widget _chosen(ProvidersState s) {
    final f = s.filter;
    final service = s.services.where((x) => x.id == f.serviceId).firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (service != null) TkBadge(service.name, color: AppColors.primaryDark),
                if (f.verification != null) VerificationBadge(f.verification!),
                if (f.active != null) TkBadge(f.active! ? 'Active' : 'Inactive', color: AppColors.primaryDark),
              ],
            ),
          ),
          TextButton(onPressed: _clear, child: const Text('Clear')),
        ],
      ),
    );
  }

  Widget _empty(bool none) => TkCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            children: [
              const Icon(Icons.handyman_outlined, size: 44, color: Color(0xFFCBD5E1)),
              const SizedBox(height: 10),
              Text(
                none ? 'You have not added any service providers yet' : 'No matching service providers found',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate900),
              ),
              const SizedBox(height: 14),
              none
                  ? ElevatedButton.icon(
                      onPressed: () => _openForm(AppRoutes.salesmanProviderAdd),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Service Provider'),
                    )
                  : OutlinedButton(onPressed: _clear, child: const Text('Clear search and filters')),
            ],
          ),
        ),
      );

  Widget _card(ServiceProvider p, {required bool busy}) {
    Widget line(String label, String value) => Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text.rich(
            TextSpan(
              text: '$label  ',
              style: const TextStyle(fontSize: 12.5, color: AppColors.slate500),
              children: [
                TextSpan(text: value.isEmpty ? '—' : value, style: const TextStyle(fontSize: 13, color: AppColors.slate700)),
              ],
            ),
          ),
        );
    return TkCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      onTap: () => _open(AppRoutes.salesmanProviderOf(p.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProviderPhoto(p),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                    if (p.business.isNotEmpty) Text(p.business, style: const TextStyle(fontSize: 12.5, color: AppColors.slate500)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              VerificationBadge(p.verification),
            ],
          ),
          const SizedBox(height: 6),
          line('Mobile', p.mobile),
          line('Services', p.services),
          line('Service areas', p.areas.join(' · ')),
          line('Pincode', p.pincode),
          const SizedBox(height: 10),
          const Divider(height: 1),
          Row(
            children: [
              IgnorePointer(
                ignoring: busy,
                child: Opacity(opacity: busy ? 0.5 : 1, child: TkToggle(value: p.active, onChanged: (_) => _toggle(p))),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${p.active ? 'Active' : 'Inactive'}\nAdded ${p.createdOn}',
                    style: const TextStyle(fontSize: 11.5, height: 1.35, color: AppColors.slate500)),
              ),
              IconButton(
                tooltip: 'View',
                onPressed: () => _open(AppRoutes.salesmanProviderOf(p.id)),
                icon: const Icon(Icons.visibility_outlined, size: 20, color: AppColors.info),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: busy ? null : () => _openForm(AppRoutes.salesmanProviderEditOf(p.id)),
                icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.primary),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: busy ? null : () => _delete(p),
                icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
