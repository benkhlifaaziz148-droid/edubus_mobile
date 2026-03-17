import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_browser_client.dart';

MqttClient createWebMqttClient(String endpoint, String clientId) {
  return MqttBrowserClient(endpoint, clientId);
}
