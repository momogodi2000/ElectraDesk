import 'package:equatable/equatable.dart';

enum UserRole { master, admin, caissier, vendeur, comptable }

class UserEntity extends Equatable {
  const UserEntity({
    required this.id,
    required this.employeeId,
    required this.login,
    required this.role,
    this.lastLogin,
  });

  final int id;
  final int employeeId;
  final String login;
  final UserRole role;
  final DateTime? lastLogin;

  @override
  List<Object?> get props => [id, employeeId, login, role, lastLogin];
}
