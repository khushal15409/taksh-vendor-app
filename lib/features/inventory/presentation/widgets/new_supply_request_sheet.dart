import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/supply.dart';

/// Result of the sheet: the lines plus the chosen payment slip name (if any).
class NewSupplyRequestResult {
  const NewSupplyRequestResult(this.lines, this.total, this.slipName);
  final List<SupplyLine> lines;
  final double total;
  final String? slipName;
}

class _LineControllers {
  final TextEditingController item = TextEditingController();
  final TextEditingController qty = TextEditingController(text: '1');
  final TextEditingController rate = TextEditingController(text: '0');
  final TextEditingController description = TextEditingController();

  void dispose() {
    item.dispose();
    qty.dispose();
    rate.dispose();
    description.dispose();
  }
}

/// "Ask for supplies" form (web: inventory-requests/index, sp-lines).
class NewSupplyRequestSheet extends StatefulWidget {
  const NewSupplyRequestSheet({super.key});

  @override
  State<NewSupplyRequestSheet> createState() => _NewSupplyRequestSheetState();
}

class _NewSupplyRequestSheetState extends State<NewSupplyRequestSheet> {
  final _formKey = GlobalKey<FormState>();
  final List<_LineControllers> _lines = [_LineControllers()];
  final ImagePicker _picker = ImagePicker();
  String? _slipName;

  @override
  void dispose() {
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _pickSlip() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery);
      if (file != null && mounted) setState(() => _slipName = file.name);
    } catch (_) {
      // Picker not available (UI-only build); ignore.
    }
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  String? _minOne(String? v) {
    final n = int.tryParse((v ?? '').trim());
    return (n == null || n < 1) ? 'Min 1' : null;
  }

  String? _nonNegative(String? v) {
    final n = double.tryParse((v ?? '').trim());
    return (n == null || n < 0) ? 'Min 0' : null;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final lines = <SupplyLine>[];
    var total = 0.0;
    for (final l in _lines) {
      final qty = int.tryParse(l.qty.text.trim()) ?? 1;
      final rate = double.tryParse(l.rate.text.trim()) ?? 0;
      total += qty * rate;
      lines.add(SupplyLine(item: l.item.text.trim(), qty: qty));
    }
    Navigator.of(context).pop(NewSupplyRequestResult(lines, total, _slipName));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Ask for supplies',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                const SizedBox(height: 2),
                const Text('Add a line for each thing you need.',
                    style: TextStyle(fontSize: 12, color: AppColors.slate500)),
                const SizedBox(height: 14),
                for (var i = 0; i < _lines.length; i++) ...[
                  _lineCard(i),
                  const SizedBox(height: 10),
                ],
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                    onPressed: () => setState(() => _lines.add(_LineControllers())),
                    child: const Text('+ Another item'),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Payment slip (if you have one)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700)),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _pickSlip,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.attach_file, size: 18, color: AppColors.slate500),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _slipName ?? 'Choose file (PDF, PNG, JPG)',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: _slipName == null ? AppColors.slate500 : AppColors.slate900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: TkButton('Send request', onPressed: _submit),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _lineCard(int i) {
    final l = _lines[i];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.slateBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Item ${i + 1}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.slate500)),
              ),
              if (_lines.length > 1)
                InkWell(
                  onTap: () => setState(() {
                    final removed = _lines.removeAt(i);
                    removed.dispose();
                  }),
                  child: const Icon(Icons.close, size: 20, color: AppColors.danger),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: l.item,
            validator: _required,
            decoration: const InputDecoration(labelText: 'Item', hintText: 'Bag seal'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: l.qty,
                  validator: _minOne,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: l.rate,
                  validator: _nonNegative,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Rate'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: l.description,
            validator: _required,
            decoration: const InputDecoration(labelText: 'What it is for'),
          ),
        ],
      ),
    );
  }
}
