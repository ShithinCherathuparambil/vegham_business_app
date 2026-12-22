import 'package:equatable/equatable.dart';

enum UserRole {
  shopOwner('shop_owner'),
  admin('admin');

  const UserRole(this.apiValue);
  final String apiValue;

  static UserRole fromApi(String value) {
    return UserRole.values.firstWhere(
      (r) => r.apiValue == value,
      orElse: () => UserRole.shopOwner,
    );
  }
}

class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.mobile,
    required this.role,
    this.mustChangePassword = false,
  });

  final String id;
  final String name;
  final String email;
  final String mobile;
  final UserRole role;
  final bool mustChangePassword;

  AuthUser copyWith({
    String? name,
    String? email,
    String? mobile,
    bool? mustChangePassword,
  }) {
    return AuthUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      mobile: mobile ?? this.mobile,
      role: role,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    );
  }

  @override
  List<Object?> get props => [id, name, email, mobile, role, mustChangePassword];
}

abstract interface class AuthRepository {
  Future<AuthUser?> restoreSession();
  Future<AuthUser> login({required String email, required String password});
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  });
  Future<void> logout();
}
