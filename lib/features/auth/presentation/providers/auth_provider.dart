import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  void logout() {
    _repo.logout();
    state = const AsyncValue.data(null);
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});
