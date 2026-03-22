import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Service to detect network connectivity status
class ConnectivityService {
  ConnectivityService() : _connectivity = Connectivity();

  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  /// Current connectivity results
  List<ConnectivityResult> _lastResults = [ConnectivityResult.none];

  /// Stream of connectivity changes
  final _controller = StreamController<bool>.broadcast();

  /// Emits true when online, false when offline
  Stream<bool> get onConnectivityChanged => _controller.stream;

  /// Whether the device appears to be online
  bool get isOnline {
    return _lastResults.any((r) =>
        r == ConnectivityResult.wifi ||
        r == ConnectivityResult.ethernet ||
        r == ConnectivityResult.mobile ||
        r == ConnectivityResult.vpn);
  }

  /// Check current connectivity
  Future<bool> checkConnectivity() async {
    _lastResults = await _connectivity.checkConnectivity();
    return isOnline;
  }

  /// Start listening for connectivity changes
  void startListening() async {
    _lastResults = await _connectivity.checkConnectivity();
    _controller.add(isOnline);
    _subscription?.cancel();
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      _lastResults = results;
      _controller.add(isOnline);
    });
  }

  /// Stop listening
  void dispose() {
    _subscription?.cancel();
    _controller.close();
  }
}
