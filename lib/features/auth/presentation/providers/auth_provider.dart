import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:electradesk/core/database/app_database.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/entities/user_entity.dart';

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AsyncValue<UserEntity?>>((ref) {
  return AuthNotifier(ref.read(authRepositoryProvider));
});

class AuthNotifier extends StateNotifier<AsyncValue<UserEntity?>> {
  AuthNotifier(this._repo) : super(const AsyncValue.data(null)) {
    _checkSession();
  }

  final AuthRepository _repo;

  Future<void> _checkSession() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      return _repo.getCurrentUser();
    });
  }

  Future<bool> login(String login, String password) async {
    final user = await _repo.login(login, password);
    if (user != null) {
      state = AsyncValue.data(user);
      return true;
    }
    return false;
  }

  Future<List<SecurityQuestion>?> getSecurityQuestions(String login) async {
    return _repo.getSecurityQuestions(login);
  }

  Future<bool> verifyQuestionsAndResetPassword({
    required String login,
    required List<String> answers,
    required String newPassword,
  }) async {
    return _repo.verifySecurityQuestionsAndResetPassword(
      login: login,
      answers: answers,
      newPassword: newPassword,
    );
  }

  Future<bool> resetPassword({
    required String login,
    required String resetCode,
    required String newPassword,
  }) async {
    return _repo.resetPassword(
      login: login,
      resetCode: resetCode,
      newPassword: newPassword,
    );
  }

  void logout() {
    _repo.logout();
    state = const AsyncValue.data(null);
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});
