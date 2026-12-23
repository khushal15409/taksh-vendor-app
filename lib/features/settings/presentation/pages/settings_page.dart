import 'package:flutter/material.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  int tab = 0;
  bool hasGst = true;
  bool gstVerified = true;
  bool panVerified = true;

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'Settings',
      route: AppRoutes.settings,
      isRoot: true,
      body: Column(
        children: [
          const SizedBox(height: 12),
          TkTabPills(
            labels: const ['Supplier Details', 'GST Details', 'PAN Details'],
            selected: tab,
            onChanged: (i) => setState(() => tab = i),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TkCard(
                  padding: const EdgeInsets.all(20),
                  child: tab == 0 ? _supplier() : (tab == 1 ? _gst() : _pan()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heading(String title, String sub, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.slate900))),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
        ],
      ),
    );
  }

  Widget _gap() => const SizedBox(height: 12);

  Widget _save(String label) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: SizedBox(width: double.infinity, child: TkButton(label, onPressed: () => _snack('Saved (demo)'))),
    );
  }

  Widget _upload(String label, String attached) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700)),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: () => _snack('Choose a file (demo)'),
          icon: const Icon(Icons.upload_file, size: 18),
          label: Text(attached),
        ),
      ],
    );
  }

  Widget _supplier() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Supplier Details', 'Business / legal information about your store.'),
        const TkTextField(label: 'Vendor / Legal Name', initialValue: 'Sharma Traders Pvt Ltd'),
        _gap(),
        const TkTextField(label: 'Owner Name', initialValue: 'Rajesh Kumar Sharma'),
        _gap(),
        const TkTextField(label: 'Shop Name', initialValue: 'Sharma Electronics & Gifts'),
        _gap(),
        const TkTextField(label: 'Business Email', initialValue: 'rajesh@sharmatraders.in', keyboardType: TextInputType.emailAddress),
        _gap(),
        const TkTextField(label: 'Business Mobile', initialValue: '9822012345', keyboardType: TextInputType.phone, maxLength: 10),
        _gap(),
        const TkTextField(label: 'Pincode', initialValue: '411001', keyboardType: TextInputType.number, maxLength: 6),
        _gap(),
        const TkTextField(label: 'Registered Address', initialValue: '12, MG Road, Camp, Pune, Maharashtra 411001', maxLines: 2),
        _gap(),
        const TkTextField(label: 'Shop Address', initialValue: 'Shop 4, Koregaon Park Plaza, Pune, Maharashtra 411001', maxLines: 2),
        _save('Save Supplier Details'),
      ],
    );
  }

  Widget _gst() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(
          'GST Details',
          'GST registration information.',
          trailing: TkBadge(gstVerified ? 'Verified' : 'Not verified', color: gstVerified ? AppColors.success : AppColors.warning),
        ),
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                label: const Center(child: Text('I have GST')),
                selected: hasGst,
                selectedColor: AppColors.primarySoft,
                onSelected: (_) => setState(() => hasGst = true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ChoiceChip(
                label: const Center(child: Text('No GST')),
                selected: !hasGst,
                selectedColor: AppColors.primarySoft,
                onSelected: (_) => setState(() => hasGst = false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (hasGst) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                child: TkTextField(label: 'GST Number', hint: 'e.g. 22AAAAA0000A1Z5', initialValue: '27AAPFS1234C1Z5', maxLength: 15),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: () => setState(() => gstVerified = true),
                  child: const Text('Verify'),
                ),
              ),
            ],
          ),
          _gap(),
          _upload('GST Certificate', 'gst_certificate.pdf'),
        ] else ...[
          const TkTextField(label: 'Non-GST EID Number', hint: 'Enter EID number'),
          _gap(),
          _upload('EID Certificate', 'Upload file'),
        ],
        _save('Save GST Details'),
      ],
    );
  }

  Widget _pan() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(
          'PAN Details',
          'Permanent Account Number of the business or owner.',
          trailing: TkBadge(panVerified ? 'Verified' : 'Not verified', color: panVerified ? AppColors.success : AppColors.warning),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(
              child: TkTextField(label: 'PAN Number', hint: 'e.g. ABCDE1234F', initialValue: 'AAPFS1234C', maxLength: 10),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: () => setState(() => panVerified = true),
                child: const Text('Verify'),
              ),
            ),
          ],
        ),
        _gap(),
        _upload('PAN Card', 'pan_card.jpg'),
        _save('Save PAN Details'),
      ],
    );
  }
}
