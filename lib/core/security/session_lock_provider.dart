import 'package:flutter_riverpod/flutter_riverpod.dart';

final sessionLockProvider =
    StateNotifierProvider<SessionLockNotifier, bool>((ref) {
  return SessionLockNotifier();
});

class SessionLockNotifier extends StateNotifier<bool> {
  SessionLockNotifier() : super(false);

  void lock() => state = true;
  void unlock() => state = false;
}

