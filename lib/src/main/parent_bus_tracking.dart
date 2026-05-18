part of 'package:edubus/main.dart';

class ParentBusTrackingScreen extends StatefulWidget {
  final int parentId;
  final String apiBaseUrl;

  const ParentBusTrackingScreen({
    super.key,
    required this.parentId,
    required this.apiBaseUrl,
  });

  @override
  State<ParentBusTrackingScreen> createState() => _ParentBusTrackingScreenState();
}

class _ParentBusTrackingScreenState extends State<ParentBusTrackingScreen> {
  static const _statusColors = {
    'active': Color(0xFF10B981),
    'late': Color(0xFFF59E0B),
    'alert': Color(0xFFEF4444),
  };

  final MapController _mapController = MapController();
  final MqttService _mqtt = MqttService();
  Timer? _followTimer;

  final Map<String, _BusTrackItem> _buses = {};
  final Set<String> _followedBuses = {};

  @override
  void initState() {
    super.initState();
    // Initialize with a mock last-known location so a marker appears immediately,
    // just like the web app's static HTML markers.
    _buses['BUS-01'] = _BusTrackItem(
      id: 'BUS-01',
      speedLabel: '0 km/h',
      eta: 'Inconnu',
      students: 0,
      status: 'active',
      x: 36.8065,
      y: 10.1815,
    );
    _followedBuses.add('BUS-01');

    _listenToBusLocations();
    _startFollowTimer();
  }
  
  void _startFollowTimer() {
    _followTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (_buses.isNotEmpty && _followedBuses.isNotEmpty && mounted) {
        final firstBusId = _followedBuses.first;
        final bus = _buses[firstBusId];
        if (bus != null) {
          try {
            _mapController.move(
              LatLng(bus.x, bus.y),
              _mapController.camera.zoom >= 13.0
                  ? _mapController.camera.zoom
                  : 15.0,
            );
          } catch (e) {
            // Ignore errors during map move
          }
        }
      }
    });
  }

  void _processBusData(String busId, dynamic busData) {
    if (busData is Map) {
      final lat = busData['lat'] ?? busData['latitude'];
      final lng = busData['lng'] ?? busData['longitude'];
      final speed = busData['speed'] ?? busData['vitesse'] ?? '0';
      
      if (lat != null && lng != null) {
        final latVal = double.tryParse(lat.toString()) ?? 0.0;
        final lngVal = double.tryParse(lng.toString()) ?? 0.0;
        
        if (!_buses.containsKey(busId)) {
          _buses[busId] = _BusTrackItem(
            id: busId,
            speedLabel: '$speed km/h',
            eta: 'Inconnu',
            students: 0,
            status: 'active',
            x: latVal,
            y: lngVal,
          );
          _followedBuses.add(busId);
        } else {
          _buses[busId]!.speedLabel = '$speed km/h';
          _buses[busId]!.x = latVal;
          _buses[busId]!.y = lngVal;
          if (_followedBuses.isEmpty) _followedBuses.add(busId);
        }
      }
    }
  }

  void _listenToBusLocations() async {
    // Listen to MQTT for real-time updates
    await _mqtt.connect((String message) {
      try {
        final rawData = jsonDecode(message);
        if (rawData is Map && mounted) {
          setState(() {
            if (rawData.containsKey('lat') || rawData.containsKey('latitude')) {
              final busId = rawData['id'] ?? rawData['busId'] ?? 'BUS-01';
              _processBusData(busId.toString(), rawData);
            } else {
              rawData.forEach((key, value) {
                _processBusData(key.toString(), value);
              });
            }
          });
        }
      } catch (e) {
        // ignore
      }
    }, 'edubus/location');
  }

  @override
  void dispose() {
    _mqtt.disconnect();
    _followTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = _buses.values.where((b) => b.status == 'active').length;
    final late = _buses.values.where((b) => b.status == 'late').length;
    final alert = _buses.values.where((b) => b.status == 'alert').length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Suivi du bus',
          style: GoogleFonts.syne(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _statsRow(active: active, late: late, alert: alert),
          const SizedBox(height: 12),
          _buildMapCard(),
          const SizedBox(height: 12),
          _buildBusListCard(),
        ],
      ),
    );
  }

  Widget _statsRow({required int active, required int late, required int alert}) {
    return Row(
      children: [
        Expanded(child: _miniStat('En route', '$active', const Color(0xFF10B981))),
        const SizedBox(width: 10),
        Expanded(child: _miniStat('En retard', '$late', const Color(0xFFF59E0B))),
        const SizedBox(width: 10),
        Expanded(child: _miniStat('Alerte', '$alert', const Color(0xFFEF4444))),
      ],
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        border: Border.all(color: const Color(0xFF243049)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: GoogleFonts.syne(
              fontSize: 20,
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildMapCard() {
    return Container(
      height: 360,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF243049)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            Positioned.fill(
              child: FlutterMap(
                mapController: _mapController,
                options: const MapOptions(
                  initialCenter: LatLng(36.8065, 10.1815),
                  initialZoom: 15.0,
                  maxZoom: 18.0,
                  minZoom: 5.0,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.edubus',
                  ),
                  MarkerLayer(
                    markers: _buses.values.map((bus) {
                      final isActiveFocus = _followedBuses.contains(bus.id);
                      return Marker(
                        point: LatLng(bus.x, bus.y),
                        width: isActiveFocus ? 56 : 40,
                        height: isActiveFocus ? 56 : 40,
                        child: Transform.scale(
                          scale: isActiveFocus ? 1.3 : 1.0,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (isActiveFocus)
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFF3B82F6),
                                      width: 2,
                                    ),
                                  ),
                                ),
                              Image.network(
                                'https://cdn-icons-png.flaticon.com/512/3448/3448339.png',
                                width: 38,
                                height: 38,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: _statusColors[bus.status] ?? const Color(0xFF3B82F6),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.directions_bus, color: Colors.white, size: 20),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xCC0F172A),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Ecole Centrale',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
            if (_followedBuses.isNotEmpty)
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xCC0F172A),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF3B82F6)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.my_location, size: 14, color: const Color(0xFF3B82F6)),
                      const SizedBox(width: 6),
                      Text(
                        'Suivi: ${_followedBuses.first}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_buses.length > 1)
              Positioned(
                right: 8,
                bottom: 60,
                child: FloatingActionButton.small(
                  heroTag: 'toggleFollow',
                  onPressed: () {
                    setState(() {
                      final current = _followedBuses.isEmpty ? null : _followedBuses.first;
                      final busIds = _buses.keys.toList();
                      if (current == null) {
                        _followedBuses.add(busIds.first);
                      } else {
                        final currentIndex = busIds.indexOf(current);
                        final nextIndex = (currentIndex + 1) % busIds.length;
                        _followedBuses.clear();
                        _followedBuses.add(busIds[nextIndex]);
                      }
                    });
                  },
                  backgroundColor: const Color(0xFF3B82F6),
                  child: const Icon(Icons.my_location, size: 20),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBusListCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF243049)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Detail des bus',
            style: GoogleFonts.syne(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          if (_buses.isEmpty)
            const Text('Aucun bus en circulation', style: TextStyle(color: Color(0xFF94A3B8)))
          else
            ..._buses.values.map((bus) {
              final color = _statusColors[bus.status] ?? Colors.blue;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF243049)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(Icons.directions_bus_rounded, color: color, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${bus.id} · ${bus.speedLabel}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'ETA ${bus.eta} · ${bus.students} eleves',
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _BusTrackItem {
  final String id;
  String speedLabel;
  String eta;
  int students;
  String status;
  double x;
  double y;

  _BusTrackItem({
    required this.id,
    required this.speedLabel,
    required this.eta,
    required this.students,
    required this.status,
    required this.x,
    required this.y,
  });
}
