import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/domain/entities/registration.dart';
import '../../../auth/presentation/widgets/upload_tile.dart';
import '../../domain/entities/supply.dart';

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
  const NewSupplyRequestSheet({super.key, required this.onSend});

  /// Sends the request: null when it went through (the sheet closes), else what went wrong.
  final Future<String?> Function(List<NewSupplyLine> lines, String? slipPath) onSend;

  @override
  State<NewSupplyRequestSheet> createState() => _NewSupplyRequestSheetState();
}

class _NewSupplyRequestSheetState extends State<NewSupplyRequestSheet> {
  final _formKey = GlobalKey<FormState>();
  final List<_LineControllers> _lines = [_LineControllers()];
  List<PickedDoc> _slip = const [];
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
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

  Future<void> _submit() async {
    if (_sending || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final error = await widget.onSend([
      for (final l in _lines)
        NewSupplyLine(
          item: l.item.text.trim(),
          qty: int.parse(l.qty.text.trim()),
          rate: double.parse(l.rate.text.trim()),
          description: l.description.text.trim(),
        ),
    ], _slip.isEmpty ? null : _slip.first.path);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _sending = false;
        _error = error;
      });
    }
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
                UploadTile(
                  label: 'Payment slip (if you have one)',
                  value: _slip,
                  maxMb: 10,
                  onChanged: (docs) => setState(() => _slip = docs),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(_error!, style: const TextStyle(fontSize: 13, color: AppColors.danger)),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: TkButton(_sending ? 'Sending...' : 'Send request', onPressed: _submit),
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
            inputFormatters: [LengthLimitingTextInputFormatter(100)],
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
            inputFormatters: [LengthLimitingTextInputFormatter(500)],
            validator: _required,
            decoration: const InputDecoration(labelText: 'What it is for'),
          ),
        ],
      ),
    );
  }
}
