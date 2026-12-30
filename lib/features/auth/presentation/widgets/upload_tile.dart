import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/registration.dart';

/// A document field: camera, gallery or (when PDFs are allowed) the phone's files. Checks the file
/// type and size against the same limits the server enforces, and takes part in Form validation.
class UploadTile extends FormField<List<PickedDoc>> {
  UploadTile({
    super.key,
    required String label,
    required List<PickedDoc> value,
    required ValueChanged<List<PickedDoc>> onChanged,
    List<String> extensions = const ['jpg', 'jpeg', 'png', 'pdf'],
    int maxMb = 15,
    bool required = false,
    bool multiple = false,
  }) : super(
          initialValue: value,
          validator: required
              ? (List<PickedDoc>? v) => (v == null || v.isEmpty) ? 'Attach the ${label.toLowerCase()}' : null
              : null,
          builder: (state) => _UploadBody(
            label: label,
            docs: value, // the form model is the source of truth, not the field state
            extensions: extensions,
            maxMb: maxMb,
            required: required,
            multiple: multiple,
            errorText: state.errorText,
            onPicked: (docs) {
              state.didChange(docs);
              onChanged(docs);
            },
          ),
        );
}

/// The same picker without the tile, for a screen with its own button: camera, gallery or file.
Future<void> pickDocument(
  BuildContext context, {
  required ValueChanged<PickedDoc> onPicked,
  List<String> extensions = const ['jpg', 'jpeg', 'png', 'pdf'],
  int maxMb = 5,
}) =>
    _UploadBody(
      label: '',
      docs: const [],
      extensions: extensions,
      maxMb: maxMb,
      required: false,
      multiple: false,
      errorText: null,
      onPicked: (docs) => onPicked(docs.first),
    )._choose(context);

class _UploadBody extends StatelessWidget {
  const _UploadBody({
    required this.label,
    required this.docs,
    required this.extensions,
    required this.maxMb,
    required this.required,
    required this.multiple,
    required this.errorText,
    required this.onPicked,
  });

  final String label;
  final List<PickedDoc> docs;
  final List<String> extensions;
  final int maxMb;
  final bool required;
  final bool multiple;
  final String? errorText;
  final ValueChanged<List<PickedDoc>> onPicked;

  bool get _allowPdf => extensions.contains('pdf');

  String get _hint =>
      '${extensions.where((e) => e != 'jpeg').map((e) => e.toUpperCase()).join(', ')} (max ${maxMb}MB)${required ? '' : ' - Optional'}';

  Future<void> _choose(BuildContext context) async {
    if (multiple) {
      await _fromGallery(context);
      return;
    }
    final source = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('Take a photo'), onTap: () => Navigator.pop(ctx, 'camera')),
            ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Choose from gallery'), onTap: () => Navigator.pop(ctx, 'gallery')),
            if (_allowPdf)
              ListTile(leading: const Icon(Icons.folder_open), title: const Text('Choose a file (PDF or image)'), onTap: () => Navigator.pop(ctx, 'file')),
          ],
        ),
      ),
    );
    if (source == null || !context.mounted) return;

    try {
      if (source == 'file') {
        final res = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: extensions);
        final f = res?.files.single;
        if (f?.path != null) await _accept(context, [PickedDoc(path: f!.path!, name: f.name, sizeBytes: f.size)]);
      } else {
        final x = await ImagePicker().pickImage(
          source: source == 'camera' ? ImageSource.camera : ImageSource.gallery,
          imageQuality: 85,
          maxWidth: 2400,
        );
        if (x != null) await _accept(context, [PickedDoc(path: x.path, name: x.name, sizeBytes: await x.length())]);
      }
    } catch (_) {
      if (context.mounted) _say(context, 'Could not open that. Please try again.');
    }
  }

  Future<void> _fromGallery(BuildContext context) async {
    try {
      final xs = await ImagePicker().pickMultiImage(imageQuality: 85, maxWidth: 2400);
      if (xs.isEmpty || !context.mounted) return;
      final picked = <PickedDoc>[];
      for (final x in xs) {
        picked.add(PickedDoc(path: x.path, name: x.name, sizeBytes: await x.length()));
      }
      if (context.mounted) await _accept(context, picked);
    } catch (_) {
      if (context.mounted) _say(context, 'Could not open the gallery.');
    }
  }

  /// Same limits as the server: file type, and size.
  Future<void> _accept(BuildContext context, List<PickedDoc> picked) async {
    for (final d in picked) {
      final ext = d.name.contains('.') ? d.name.split('.').last.toLowerCase() : '';
      if (!extensions.contains(ext)) {
        _say(context, '${d.name}: only ${extensions.where((e) => e != 'jpeg').map((e) => e.toUpperCase()).join(', ')} files are allowed.');
        return;
      }
      final size = d.sizeBytes > 0 ? d.sizeBytes : await File(d.path).length();
      if (size > maxMb * 1024 * 1024) {
        _say(context, '${d.name} is over ${maxMb}MB. Pick a smaller file.');
        return;
      }
    }
    onPicked(multiple ? picked : [picked.first]);
  }

  void _say(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final picked = docs.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700),
              children: [if (required) const TextSpan(text: ' *', style: TextStyle(color: AppColors.danger))],
            ),
          ),
          const SizedBox(height: 6),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _choose(context),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: picked ? AppColors.primarySoft : AppColors.slateBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: errorText != null ? AppColors.danger : (picked ? AppColors.primary : AppColors.borderSoft)),
              ),
              child: Row(
                children: [
                  Icon(picked ? Icons.check_circle : Icons.upload_file, size: 20, color: picked ? AppColors.success : AppColors.slate500),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      picked ? docs.map((d) => d.name).join(', ') : (multiple ? 'Choose files' : 'Choose file'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: picked ? AppColors.text : AppColors.textMuted),
                    ),
                  ),
                  if (picked)
                    InkWell(
                      onTap: () => onPicked(const []),
                      child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.close, size: 18, color: AppColors.slate500)),
                    )
                  else
                    const Text('Browse', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              errorText ?? _hint,
              style: TextStyle(fontSize: 11, color: errorText != null ? AppColors.danger : AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
