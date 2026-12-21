class SubUser {
  const SubUser({
    required this.id,
    required this.name,
    required this.mobile,
    required this.email,
    required this.active,
    required this.permissions,
  });
  final String id;
  final String name;
  final String mobile;
  final String email;
  final bool active;
  final List<String> permissions;
}

class PermissionSection {
  const PermissionSection(this.key, this.label, this.hint);
  final String key;
  final String label;
  final String hint;
}
