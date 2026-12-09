import 'dart:io' show Platform;

/// Default API server address.
/// * Android emulator: 10.0.2.2 is the PC running Odoo.
/// * Linux / Windows / macOS desktop runs: the PC itself (localhost).
/// * Real phone: set it in the app (Account > Server, or the login screen) to `http://<PC-LAN-IP>:8099`,
///   or build with --dart-define=API_URL=https://your-server
String get kDefaultApiUrl {
  const fromBuild = String.fromEnvironment('API_URL');
  if (fromBuild.isNotEmpty) return fromBuild;
  return Platform.isAndroid ? 'http://10.0.2.2:8099' : 'http://localhost:8099';
  // return Platform.isAndroid
  //     ? 'https://server228.unifylabs.in'
  //     : 'http://localhost:8099';
}
