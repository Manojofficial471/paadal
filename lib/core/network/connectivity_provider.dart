import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Emits `true` while the device has some network path (wifi/cellular/etc.),
/// `false` when fully offline. Screens use this to swap in an [OfflineBanner]
/// or fall back to cached state instead of surfacing raw request errors.
final isOnlineProvider = StreamProvider<bool>((ref) {
  return Connectivity()
      .onConnectivityChanged
      .map((results) => !results.contains(ConnectivityResult.none));
});
