import 'package:equatable/equatable.dart';

/// A staff login for the shop, with the sections it may open.
class SubUser extends Equatable {
  const SubUser({
    required this.id,
    required this.name,
    required this.mobile,
    required this.email,
    required this.active,
    required this.permissions,
  });
  final int id;
  final String name;
  final String mobile;
  final String email;

  /// Can log in.
  final bool active;

  /// Keys of [PermissionSection]s; none means the dashboard only.
  final List<String> permissions;

  @override
  List<Object?> get props => [id, name, mobile, email, active, permissions];
}

/// A part of the panel a sub user can be given.
class PermissionSection extends Equatable {
  const PermissionSection(this.key, this.label, this.hint);
  final String key;
  final String label;
  final String hint;

  @override
  List<Object?> get props => [key, label, hint];
}

class SubUsersData {
  const SubUsersData({required this.users, required this.sections});
  final List<SubUser> users;
  final List<PermissionSection> sections;
}

/// What the add / edit form starts from; [user] is null when adding.
class SubUserFormData {
  const SubUserFormData({required this.sections, this.user});
  final List<PermissionSection> sections;
  final SubUser? user;
}

class SubUserDraft {
  const SubUserDraft({
    required this.name,
    required this.mobile,
    required this.email,
    required this.active,
    required this.permissions,
  });
  final String name;
  final String mobile;
  final String email;
  final bool active;
  final List<String> permissions;
}
