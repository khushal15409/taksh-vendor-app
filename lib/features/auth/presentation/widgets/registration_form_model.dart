import 'package:flutter/material.dart';

import '../../domain/entities/registration.dart';

/// Everything typed and picked in the three registration steps, in one place so the last step can
/// send it. Field names are the server's (same as the vendor web form), which is also how the
/// step 1 check "locks" values: it names the fields it filled.
class RegistrationFormModel extends ChangeNotifier {
  static const List<String> textFields = [
    'shop_name', 'shop_address', 'shop_pincode', 'shop_latitude', 'shop_longitude',
    'pickup_address', 'pickup_pincode', 'pickup_latitude', 'pickup_longitude',
    'owner_name', 'owner_address', 'owner_pincode', 'owner_latitude', 'owner_longitude',
    'mobile_number', 'email',
    'gst_number', 'fssai_number', 'eid_number',
    'aadhaar_number', 'pan_number',
    'bank_account_number', 'ifsc_code', 'bank_holder_name', 'bank_name', 'bank_branch',
  ];

  /// Fields that belong to each step, to take the person to the step a server error is about.
  static const Map<int, List<String>> stepOf = {
    0: ['gst_plan'],
    2: ['aadhaar_number', 'aadhaar_file', 'aadhaar_back_file', 'pan_number', 'pan_file', 'pan_verified',
        'bank_account_number', 'ifsc_code', 'bank_holder_name', 'bank_name', 'bank_branch', 'bank_file', 'bank_verified'],
  };

  /// 0 / 1 / 2 for the step a field is on (anything not listed is on step 2, the details step: index 1).
  static int stepFor(String field) {
    if (stepOf[0]!.contains(field)) return 0;
    if (stepOf[2]!.contains(field)) return 2;
    return 1;
  }

  final Map<String, TextEditingController> _c = {for (final f in textFields) f: TextEditingController()};
  final Map<String, List<PickedDoc>> _files = {};
  final Set<String> _locked = {};

  bool pickupSame = true;

  TextEditingController c(String name) => _c[name]!;

  String text(String name) => _c[name]!.text.trim();

  bool isLocked(String name) => _locked.contains(name);

  List<PickedDoc> files(String key) => _files[key] ?? const [];

  void setFiles(String key, List<PickedDoc> docs) {
    if (docs.isEmpty) {
      _files.remove(key);
    } else {
      _files[key] = docs;
    }
    notifyListeners();
  }

  void setPickupSame(bool v) {
    pickupSame = v;
    notifyListeners();
  }

  /// Step 1 passed: put the checked values in step 2 and lock them.
  void applyCheck(BusinessCheck check) {
    _unlock();
    check.fill.forEach((name, value) {
      final ctl = _c[name];
      if (ctl == null) return; // pan_verified and the like are not text fields
      ctl.text = value;
      _locked.add(name);
    });
    notifyListeners();
  }

  /// "Change" in step 1: the checked values unlock and are cleared.
  void clearCheck() {
    _unlock();
    notifyListeners();
  }

  void _unlock() {
    for (final name in _locked) {
      _c[name]?.clear();
    }
    _locked.clear();
  }

  /// What is posted, like the web form: only filled fields, only the papers of the chosen path (GST or not).
  RegistrationSubmission build(BusinessCheck check, {required bool panVerified, required bool bankVerified}) {
    final fields = <String, String>{'gst_plan': check.token};

    for (final name in textFields) {
      if (name == 'eid_number') continue; // only a check can set it; the server fills it
      if (name == 'gst_number' && !check.isGst) continue;
      if (pickupSame && name.startsWith('pickup_')) continue;
      var value = text(name);
      if (value.isEmpty) continue;
      if (name == 'pan_number' || name == 'ifsc_code' || name == 'gst_number') value = value.toUpperCase();
      if (name == 'bank_account_number') value = value.replaceAll(RegExp(r'\s+'), '');
      fields[name] = value;
    }
    fields['pan_verified'] = panVerified ? '1' : '0';
    fields['bank_verified'] = bankVerified ? '1' : '0';

    const fileKeys = [
      'shop_images', 'owner_image', 'gst_file', 'non_gst_file', 'fssai_file', 'msme_file', 'shop_agreement_file',
      'aadhaar_file', 'aadhaar_back_file', 'pan_file', 'bank_file',
    ];
    final files = <String, List<PickedDoc>>{};
    for (final key in fileKeys) {
      if (key == 'gst_file' && !check.isGst) continue;
      if (key == 'non_gst_file' && check.isGst) continue;
      final docs = _files[key];
      if (docs != null && docs.isNotEmpty) files[key] = docs;
    }

    return RegistrationSubmission(fields: fields, files: files);
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }
}
