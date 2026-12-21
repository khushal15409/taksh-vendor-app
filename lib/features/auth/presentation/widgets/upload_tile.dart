import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';

/// File upload placeholder: opens the gallery and shows the picked file name(s).
class UploadTile extends StatefulWidget {
  const UploadTile({
    super.key,
    required this.label,
    this.hint = 'PDF, JPG, PNG (max 15MB) - Optional',
    this.required = false,
    this.multiple = false,
  });

  final String label;
  final String hint;
  final bool required;
  final bool multiple;

  @override
  State<UploadTile> createState() => _UploadTileState();
}

class _UploadTileState extends State<UploadTile> {
  final ImagePicker _picker = ImagePicker();
  List<String> _names = <String>[];

  Future<void> _pick() async {
    try {
      if (widget.multiple) {
        final files = await _picker.pickMultiImage();
        if (!mounted || files.isEmpty) return;
        setState(() => _names = files.map((f) => f.name).toList());
      } else {
        final file = await _picker.pickImage(source: ImageSource.gallery);
        if (!mounted || file == null) return;
        setState(() => _names = <String>[file.name]);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open the gallery.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final picked = _names.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: widget.label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700),
              children: [
                if (widget.required) const TextSpan(text: ' *', style: TextStyle(color: AppColors.danger)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: _pick,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: picked ? AppColors.primarySoft : AppColors.slateBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: picked ? AppColors.primary : AppColors.borderSoft),
              ),
              child: Row(
                children: [
                  Icon(picked ? Icons.check_circle : Icons.upload_file,
                      size: 20, color: picked ? AppColors.success : AppColors.slate500),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      picked ? _names.join(', ') : (widget.multiple ? 'Choose files' : 'Choose file'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: picked ? AppColors.text : AppColors.textMuted),
                    ),
                  ),
                  const Text('Browse',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(widget.multiple && widget.hint.contains('PDF') ? widget.hint : widget.hint,
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ),
        ],
      ),
    );
  }
}
