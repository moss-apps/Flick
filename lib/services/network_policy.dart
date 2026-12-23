import 'package:connectivity_plus/connectivity_plus.dart';

/// Transport policy for downloads and speculative prefetch.
///
/// Wi-Fi-only means unmetered local transport (Wi-Fi or Ethernet), not
/// internet reachability: a NAS/DAP LAN without internet must still sync and
/// download.
class NetworkPolicy {
  NetworkPolicy({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  Future<bool> isUnmetered() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return results.any(
        (r) =>
            r == ConnectivityResult.wifi ||
            r == ConnectivityResult.ethernet ||
            r == ConnectivityResult.vpn,
      );
    } catch (_) {
      // If the platform cannot report transport, do not block an explicit
      // user action behind a false negative.
      return true;
    }
  }

  Stream<bool> get changes => _connectivity.onConnectivityChanged.map(
    (results) => results.any(
      (r) =>
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.ethernet ||
          r == ConnectivityResult.vpn,
    ),
  );
}
