import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:edubus/mqtt_service.dart';

class EleveMapScreen extends StatefulWidget {
  final String busId;
  const EleveMapScreen({super.key, this.busId = 'bus1'});

  @override
  State<EleveMapScreen> createState() => _EleveMapScreenState();
}

class _EleveMapScreenState extends State<EleveMapScreen> {
  final MapController _mapController = MapController();
  final MqttService _mqtt = MqttService();
  
  // Initialize with a mock/last-known location to match the web app's static marker behavior
  LatLng? _busLocation = const LatLng(36.8065, 10.1815);

  @override
  void initState() {
    super.initState();
    _listenToBusLocation();
  }

  void _updateLocation(dynamic busData) {
    if (busData is Map) {
      final lat = busData['lat'] ?? busData['latitude'];
      final lng = busData['lng'] ?? busData['longitude'];
      if (lat != null && lng != null) {
        final latVal = double.tryParse(lat.toString()) ?? 0.0;
        final lngVal = double.tryParse(lng.toString()) ?? 0.0;
        if (mounted) {
          setState(() {
            _busLocation = LatLng(latVal, lngVal);
          });
          _mapController.move(LatLng(latVal, lngVal), 15.0);
        }
      }
    }
  }

  void _listenToBusLocation() async {
    // Listen to MQTT for real-time
    await _mqtt.connect((String message) {
      try {
        final rawData = jsonDecode(message);
        dynamic busData = rawData;
        
        if (rawData is Map && !rawData.containsKey('lat') && !rawData.containsKey('latitude')) {
          if (rawData.containsKey(widget.busId)) {
            busData = rawData[widget.busId];
          } else if (rawData.isNotEmpty) {
            busData = rawData.values.first;
          }
        }
        _updateLocation(busData);
      } catch(e){}
    }, 'edubus/location');
  }

  @override
  void dispose() {
    _mqtt.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Localisation du Bus'),
        backgroundColor: const Color(0xFF1E293B),
      ),
      body: FlutterMap(
        mapController: _mapController,
        options: const MapOptions(
          initialCenter: LatLng(36.8065, 10.1815),
          initialZoom: 15.0,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.edubus',
          ),
          if (_busLocation != null)
            MarkerLayer(
              markers: [
                Marker(
                  point: _busLocation!,
                  width: 40,
                  height: 40,
                  child: Image.network(
                    'https://cdn-icons-png.flaticon.com/512/3448/3448339.png',
                    width: 38,
                    height: 38,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
