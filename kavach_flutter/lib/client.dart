import 'package:kavach_client/kavach_client.dart';
import 'package:serverpod_flutter/serverpod_flutter.dart';

/// Server URL: `--dart-define=SERVER_URL=...` wins, then
/// `assets/config.json`, then localhost:8080. On a physical phone,
/// set config.json to the laptop WiFi IP or the Cloud API URL.
final serverUrl = getServerUrl();

late final Client client;

Future<void> initializeClient() async {
  client = Client(await serverUrl)
    ..connectivityMonitor = FlutterConnectivityMonitor();
}
