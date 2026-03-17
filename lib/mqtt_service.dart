import 'dart:async';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

part 'src/mqtt/mqtt_internals.dart';

class MqttService {
  MqttServerClient? _client;
  StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>? _subscription;

  static const String _broker =
      'a05c8e8ddfae4f6a9a1c5e7def46a809.s1.eu.hivemq.cloud';
  static const int _port = 8883;
  static const String _username = 'edubus';   // ← حط اليوزر
  static const String _password = 'azizazizA1';   // ← حط الباسورد
  static const String _topic = 'edubus/chat';

  bool get isConnected =>
      _client?.connectionStatus?.state == MqttConnectionState.connected;

  Future<String?> connect(void Function(String message) onMessage) async {
    try {
      final clientId = _buildClientId();
      final client = _createConfiguredClient(
        broker: _broker,
        clientId: clientId,
        port: _port,
      );

      client.connectionMessage = _buildConnectMessage(
        clientId: clientId,
        username: _username,
        password: _password,
      );

      final status = await client.connect();
      final validationError = _validateConnection(status, client);
      if (validationError != null) return validationError;

      client.subscribe(_topic, MqttQos.atMostOnce);
      _subscription = _listenForMessages(client, onMessage);
      _client = client;
      return null;
    } catch (e) {
      return 'MQTT Error: $e';
    }
  }

  String? sendMessage(String text) {
    if (!isConnected) return 'Not connected';

    final builder = MqttClientPayloadBuilder();
    builder.addString(text);

    _client!.publishMessage(
        _topic, MqttQos.atMostOnce, builder.payload!);

    return null;
  }

  Future<void> disconnect() async {
    await _subscription?.cancel();
    _client?.disconnect();
    _client = null;
  }
}