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

  Future<String?> connect(void Function(String message) onMessage, [String? topic]) async {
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

      client.subscribe(topic ?? _topic, MqttQos.atMostOnce);
      if (topic != null && topic != _topic) {
        client.subscribe('bus_locations', MqttQos.atMostOnce);
      }
      _subscription = _listenForMessages(client, onMessage);
      _client = client;
      return null;
    } catch (e) {
      return 'MQTT Error: $e';
    }
  }

  String? publish(String topic, String message) {
    if (!isConnected) return 'Not connected';

    final builder = MqttClientPayloadBuilder();
    builder.addString(message);

    _client!.publishMessage(
        topic, MqttQos.atMostOnce, builder.payload!);

    return null;
  }

  String? sendMessage(String text) {
    return publish(_topic, text);
  }

  Future<void> disconnect() async {
    await _subscription?.cancel();
    _client?.disconnect();
    _client = null;
  }
}