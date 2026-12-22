import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/vendor_order.dart';

/// "Reject order" bottom sheet. Calls [onConfirm] with the chosen reason.
Future<void> showRejectOrderSheet(BuildContext context, VendorOrder order, ValueChanged<String> onConfirm) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _RejectSheet(order: order, onConfirm: onConfirm),
  );
}

/// Quick (30 min) orders: a single "Ready to ship?" confirmation dialog.
Future<void> showQuickReadyDialog(BuildContext context, VoidCallback onConfirm) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      icon: Container(
        width: 48,
        height: 48,
        decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
        child: const Icon(Icons.bolt, color: AppColors.primary),
      ),
      title: const Text('Ready to ship?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      content: const Text('Your order is packed and ready to ship. Are you sure you want to confirm it?',
          textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            Navigator.of(ctx).pop();
            onConfirm();
          },
          child: const Text('Yes, ready to ship'),
        ),
      ],
    ),
  );
}

/// What the Ready to Ship sheet collected: the packing photos (file paths), the QR text if any, and whether to print.
class ReadyToShipInput {
  const ReadyToShipInput({required this.imagePaths, this.qr, required this.printLabel});
  final List<String> imagePaths;
  final String? qr;
  final bool printLabel;
}

/// Standard orders: 3-step Ready to Ship sheet (photos, QR, complete).
Future<void> showReadyToShipSheet(BuildContext context, VendorOrder order, ValueChanged<ReadyToShipInput> onComplete) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _ReadyToShipSheet(order: order, onComplete: onComplete),
  );
}

/// "Get help" sheet used by the card button.
Future<void> showOrderHelpSheet(BuildContext context, VendorOrder order) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Help with ${order.number}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.slate900)),
          const SizedBox(height: 12),
          for (final t in const ['Delivery partner has not arrived', 'Customer is not reachable', 'Wrong item in the order', 'Something else'])
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(t, style: const TextStyle(fontSize: 14)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Support request created.')));
              },
            ),
        ],
      ),
    ),
  );
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader(this.title, {this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.slate900)),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(subtitle!, style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
                ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.close, color: AppColors.slate500),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _RejectSheet extends StatefulWidget {
  const _RejectSheet({required this.order, required this.onConfirm});
  final VendorOrder order;
  final ValueChanged<String> onConfirm;

  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<_RejectSheet> {
  static const List<String> _reasons = <String>[
    'Item out of stock',
    'Shop is closed',
    'Unable to deliver to this area',
    'Price or listing mistake',
    'Other',
  ];
  String? _reason;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 12, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SheetHeader('Reject order', subtitle: widget.order.number),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Why are you rejecting this order?',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _reason,
                    isExpanded: true,
                    hint: const Text('Select a reason'),
                    items: [for (final r in _reasons) DropdownMenuItem(value: r, child: Text(r))],
                    onChanged: (v) => setState(() => _reason = v),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _note,
                    maxLines: 3,
                    decoration: const InputDecoration(hintText: 'Add a note (optional)'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel'))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
                          onPressed: _reason == null
                              ? null
                              : () {
                                  Navigator.of(context).pop();
                                  widget.onConfirm(_reason ?? '');
                                },
                          child: const Text('Reject order'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadyToShipSheet extends StatefulWidget {
  const _ReadyToShipSheet({required this.order, required this.onComplete});
  final VendorOrder order;
  final ValueChanged<ReadyToShipInput> onComplete;

  @override
  State<_ReadyToShipSheet> createState() => _ReadyToShipSheetState();
}

class _ReadyToShipSheetState extends State<_ReadyToShipSheet> {
  final ImagePicker _picker = ImagePicker();
  final _qr = TextEditingController();
  final List<XFile> _files = <XFile>[];
  int _step = 1;
  bool _scanning = false;
  bool _manual = false;

  @override
  void dispose() {
    _qr.dispose();
    super.dispose();
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  ReadyToShipInput _input(bool printLabel) => ReadyToShipInput(
        imagePaths: [for (final f in _files) f.path],
        qr: _qr.text.trim().isEmpty ? null : _qr.text.trim(),
        printLabel: printLabel,
      );

  Future<void> _addPhoto() async {
    try {
      final f = await _picker.pickImage(source: ImageSource.camera);
      if (!mounted || f == null) return;
      setState(() => _files.add(f));
    } catch (_) {
      _toast('Camera is not available.');
    }
  }

  Future<void> _addVideo() async {
    try {
      final f = await _picker.pickVideo(source: ImageSource.camera);
      if (!mounted || f == null) return;
      setState(() => _files.add(f));
    } catch (_) {
      _toast('Camera is not available.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 12, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SheetHeader('Ready to Ship'),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _steps(),
                  const SizedBox(height: 16),
                  if (_step == 1) _step1() else if (_step == 2) _step2() else _step3(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _steps() {
    const labels = ['Upload Images', 'Scan QR Code', 'Complete'];
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) Expanded(child: Container(height: 2, color: _step > i ? AppColors.primary : AppColors.borderSoft)),
          Column(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: _step >= i + 1 ? AppColors.primary : AppColors.borderSoft,
                child: Text('${i + 1}',
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700, color: _step >= i + 1 ? Colors.white : AppColors.slate500)),
              ),
              const SizedBox(height: 4),
              Text(labels[i], style: const TextStyle(fontSize: 10, color: AppColors.slate700)),
            ],
          ),
        ],
      ],
    );
  }

  Widget _step1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Proof of packing', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
        const SizedBox(height: 4),
        const Text('Photos of the packed order, and a short video if you want one. Add as many as you like, up to 64MB each.',
            style: TextStyle(fontSize: 12, color: AppColors.slate500, height: 1.5)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: OutlinedButton.icon(onPressed: _addPhoto, icon: const Icon(Icons.photo_camera_outlined, size: 18), label: const Text('Add photo'))),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton.icon(onPressed: _addVideo, icon: const Icon(Icons.videocam_outlined, size: 18), label: const Text('Add video'))),
          ],
        ),
        if (_files.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (var i = 0; i < _files.length; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: AppColors.slateBg, borderRadius: BorderRadius.circular(8)),
              child: Row(
                children: [
                  const Icon(Icons.image_outlined, size: 18, color: AppColors.slate500),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_files[i].name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
                  InkWell(onTap: () => setState(() => _files.removeAt(i)), child: const Icon(Icons.close, size: 18, color: AppColors.danger)),
                ],
              ),
            ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel'))),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: () {
                  if (_files.isEmpty) {
                    _toast('Add at least one photo of the packed order.');
                    return;
                  }
                  setState(() => _step = 2);
                },
                child: const Text('Upload & Continue'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _step2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Scan QR Code', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
        const SizedBox(height: 8),
        Container(
          height: 170,
          width: double.infinity,
          decoration: BoxDecoration(
            color: _scanning ? const Color(0xFF0F172A) : AppColors.slateBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderSoft),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.qr_code_scanner, size: 56, color: _scanning ? AppColors.primary : AppColors.border),
              const SizedBox(height: 8),
              Text(_scanning ? 'Scanning...' : 'Camera opens automatically. If not, tap Start Scanner.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: _scanning ? Colors.white : AppColors.textMuted)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: _scanning ? AppColors.danger : AppColors.success),
                onPressed: () => setState(() => _scanning = !_scanning),
                child: Text(_scanning ? 'Stop Scanner' : 'Start Scanner'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton(onPressed: () => setState(() => _manual = !_manual), child: const Text('Enter Manually'))),
          ],
        ),
        if (_manual) ...[
          const SizedBox(height: 10),
          TextField(controller: _qr, decoration: const InputDecoration(hintText: 'Enter QR code')),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            TextButton(onPressed: () => setState(() => _step = 1), child: const Text('Back')),
            const Spacer(),
            TextButton(onPressed: () => setState(() => _step = 3), child: const Text('Skip for now')),
            const SizedBox(width: 6),
            ElevatedButton(
              onPressed: () {
                if (_qr.text.trim().isEmpty) {
                  _toast('Scan or enter a QR code first.');
                  return;
                }
                setState(() => _step = 3);
              },
              child: const Text('Assign QR Code'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _step3() {
    return Column(
      children: [
        const SizedBox(height: 8),
        const Icon(Icons.check_circle_outline, size: 56, color: AppColors.success),
        const SizedBox(height: 10),
        const Text('Ready to Complete',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.slate900)),
        const SizedBox(height: 6),
        const Text('Mark this order ready to ship, and choose what to print with it.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.slate500)),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onComplete(_input(true));
            },
            child: const Text('Submit & print label'),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onComplete(_input(false));
            },
            child: const Text('Submit only'),
          ),
        ),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
      ],
    );
  }
}
