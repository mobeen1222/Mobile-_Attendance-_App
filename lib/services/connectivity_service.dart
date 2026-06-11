import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Singleton ChangeNotifier that monitors network connectivity.
///
/// Usage in widgets:
///   context.watch<ConnectivityService>().isOnline
///
/// The service initialises by performing an immediate connectivity check,
/// then listens to the Connectivity plugin stream for changes.
class ConnectivityService extends ChangeNotifier {
  final Connectivity _connectivity = Connectivity();

  bool _isOnline = true; // Optimistic default; corrected on first check
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  // ─── Getters ─────────────────────────────────────────────

  /// True when the device has at least one active network interface.
  bool get isOnline => _isOnline;

  /// Convenience inverse.
  bool get isOffline => !_isOnline;

  // ─── Initialisation ──────────────────────────────────────

  ConnectivityService() {
    _initConnectivity();
    _startListening();
  }

  /// Performs an initial connectivity check on construction.
  Future<void> _initConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _updateStatus(results);
    } catch (e) {
      debugPrint('⚠️ ConnectivityService: initial check failed — $e');
    }
  }

  /// Subscribes to the Connectivity stream for ongoing updates.
  void _startListening() {
    _subscription = _connectivity.onConnectivityChanged.listen(
      _updateStatus,
      onError: (e) {
        debugPrint('⚠️ ConnectivityService: stream error — $e');
      },
    );
  }

  /// Updates [_isOnline] from a list of [ConnectivityResult] values.
  void _updateStatus(List<ConnectivityResult> results) {
    final wasOnline = _isOnline;

    // Device is online if ANY result is not "none".
    _isOnline = results.any((r) => r != ConnectivityResult.none);

    if (_isOnline != wasOnline) {
      debugPrint(
        '🌐 ConnectivityService: status → ${_isOnline ? "ONLINE" : "OFFLINE"}',
      );
      notifyListeners();
    }
  }

  // ─── Disposal ────────────────────────────────────────────

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
