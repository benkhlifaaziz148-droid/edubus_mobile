import 'package:mqtt_client/mqtt_client.dart';

MqttClient createWebMqttClient(String endpoint, String clientId) {
  throw UnsupportedError('Web MQTT client is only available on web platform');
}
