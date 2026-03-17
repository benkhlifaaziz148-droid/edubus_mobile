part of 'package:edubus/mqtt_service.dart';

String _buildClientId() {
  return 'parent_${DateTime.now().millisecondsSinceEpoch}';
}

MqttServerClient _createConfiguredClient({
  required String broker,
  required String clientId,
  required int port,
}) {
  final client = MqttServerClient(broker, clientId);

  client.port = port;
  client.secure = true; // TLS
  client.keepAlivePeriod = 60;
  client.autoReconnect = true;
  client.logging(on: false);

  client.onConnected = () {
    print('MQTT Connected');
  };

  client.onDisconnected = () {
    print('MQTT Disconnected');
  };

  return client;
}

MqttConnectMessage _buildConnectMessage({
  required String clientId,
  required String username,
  required String password,
}) {
  return MqttConnectMessage()
      .withClientIdentifier(clientId)
      .authenticateAs(username, password)
      .startClean()
      .withWillQos(MqttQos.atMostOnce);
}

String? _validateConnection(MqttClientConnectionStatus? status, MqttServerClient client) {
  if (status?.state != MqttConnectionState.connected) {
    client.disconnect();
    return 'Connection failed: ${status?.state}';
  }
  return null;
}

StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>? _listenForMessages(
  MqttServerClient client,
  void Function(String message) onMessage,
) {
  return client.updates?.listen((events) {
    final message = _payloadToString(events);
    onMessage(message);
  });
}

String _payloadToString(List<MqttReceivedMessage<MqttMessage>> events) {
  final recMess = events.first.payload as MqttPublishMessage;
  return MqttPublishPayload.bytesToStringAsString(recMess.payload.message);
}
