part of 'package:edubus/main.dart';

class Trajet {
  final int idTrajet;
  final String nomTrajet;
  final double departLat;
  final double departLng;
  final double arriveeLat;
  final double arriveeLng;
  final double? distanceKm;
  final List<dynamic> waypoints;

  Trajet({
    required this.idTrajet,
    required this.nomTrajet,
    required this.departLat,
    required this.departLng,
    required this.arriveeLat,
    required this.arriveeLng,
    this.distanceKm,
    required this.waypoints,
  });

  factory Trajet.fromJson(Map<String, dynamic> json) {
    return Trajet(
      idTrajet: json['idTrajet'] is int
          ? json['idTrajet']
          : int.tryParse(json['idTrajet']?.toString() ?? '0') ?? 0,
      nomTrajet: json['nomTrajet'] ?? '',
      departLat: double.tryParse(json['depart_lat']?.toString() ?? '0') ?? 0.0,
      departLng: double.tryParse(json['depart_lng']?.toString() ?? '0') ?? 0.0,
      arriveeLat: double.tryParse(json['arrivee_lat']?.toString() ?? '0') ?? 0.0,
      arriveeLng: double.tryParse(json['arrivee_lng']?.toString() ?? '0') ?? 0.0,
      distanceKm: json['distance_km'] != null
          ? double.tryParse(json['distance_km'].toString())
          : null,
      waypoints: json['waypoints'] is List ? json['waypoints'] : [],
    );
  }
}

class ChauffeurSessionPage extends StatefulWidget {
  final int? chauffeurId;
  final String? apiBaseUrl;

  const ChauffeurSessionPage({super.key, this.chauffeurId, this.apiBaseUrl});

  @override
  State<ChauffeurSessionPage> createState() => _ChauffeurSessionPageState();
}

class _ChauffeurSessionPageState extends State<ChauffeurSessionPage> {
  bool isLoading = true;
  List<Trajet> trajets = [];
  String? error;

  String get apiBaseUrl {
    if (widget.apiBaseUrl != null) return widget.apiBaseUrl!;
    if (kIsWeb) return 'http://localhost/edubus-admin';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2/edubus-admin';
    }
    return 'http://localhost/edubus-admin';
  }

  @override
  void initState() {
    super.initState();
    _fetchTrajets();
  }

  Future<void> _fetchTrajets() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      final url = Uri.parse('$apiBaseUrl/api/trajets.php');
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['success'] == true && decoded['data'] is List) {
          final list = decoded['data'] as List;
          setState(() {
            trajets = list.map((e) => Trajet.fromJson(e)).toList();
            isLoading = false;
          });
        } else {
          setState(() {
            error = (decoded is Map ? decoded['message'] : null) ?? 'Erreur API';
            isLoading = false;
          });
        }
      } else {
        setState(() {
          error = 'Erreur HTTP ${response.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Impossible de charger les trajets: $e';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Session Chauffeur - Mes Trajets'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchTrajets),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _fetchTrajets,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }
    if (trajets.isEmpty) {
      return const Center(child: Text('Aucun trajet disponible.'));
    }

    return ListView.builder(
      itemCount: trajets.length,
      itemBuilder: (context, index) {
        final trajet = trajets[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          elevation: 3,
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF0D47A1),
              child: Icon(Icons.directions_bus, color: Colors.white),
            ),
            title: Text(
              trajet.nomTrajet,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              trajet.distanceKm != null
                  ? 'Distance: ${trajet.distanceKm} km'
                  : 'Départ -> Arrivée',
            ),
            trailing: const Icon(Icons.map, color: Colors.blue),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ChauffeurMapScreen(trajet: trajet),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class ChauffeurMapScreen extends StatefulWidget {
  final Trajet trajet;

  const ChauffeurMapScreen({super.key, required this.trajet});

  @override
  State<ChauffeurMapScreen> createState() => _ChauffeurMapScreenState();
}

class _ChauffeurMapScreenState extends State<ChauffeurMapScreen> {
  final MapController _mapController = MapController();
  final MqttService _mqtt = MqttService();
  LatLng? _busLocation;
  double? _busSpeed;
  String _mqttStatus = 'Déconnecté';

  @override
  void initState() {
    super.initState();
    _connectMqtt();
  }

  void _connectMqtt() async {
    setState(() => _mqttStatus = 'Connexion...');
    final err = await _mqtt.connect((String message) {
      try {
        final data = jsonDecode(message);
        if (data is Map && mounted) {
          final lat = data['lat'] ?? data['latitude'];
          final lng = data['lng'] ?? data['longitude'];
          final speed = data['speed'] ?? data['vitesse'];
          
          if (lat != null && lng != null) {
            setState(() {
              _busLocation = LatLng(
                double.tryParse(lat.toString()) ?? 0.0,
                double.tryParse(lng.toString()) ?? 0.0,
              );
              if (speed != null) {
                _busSpeed = double.tryParse(speed.toString());
              }
            });
          }
        }
      } catch (e) {
        // ignore
      }
    }, 'edubus/location');

    if (mounted) {
      setState(() {
        _mqttStatus = err == null ? 'Connecté' : 'Erreur: $err';
      });
    }
  }

  @override
  void dispose() {
    _mqtt.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final start = LatLng(widget.trajet.departLat, widget.trajet.departLng);
    final end = LatLng(widget.trajet.arriveeLat, widget.trajet.arriveeLng);

    final markers = <Marker>[
      Marker(
        point: start,
        width: 45,
        height: 45,
        child: Container(
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: const Icon(Icons.play_circle_filled, color: Colors.green, size: 40),
        ),
      ),
      Marker(
        point: end,
        width: 45,
        height: 45,
        child: Container(
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: const Icon(Icons.flag, color: Colors.red, size: 40),
        ),
      ),
    ];

    if (_busLocation != null) {
      markers.add(
        Marker(
          point: _busLocation!,
          width: 60,
          height: 60,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 4)],
                ),
                child: const Icon(Icons.directions_bus, color: Colors.white, size: 30),
              ),
              if (_busSpeed != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${_busSpeed!.toStringAsFixed(0)} km/h',
                    style: const TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    final routePoints = <LatLng>[start];
    for (final wp in widget.trajet.waypoints) {
      if (wp is Map && wp['lat'] != null && wp['lng'] != null) {
        final lat = double.tryParse(wp['lat'].toString());
        final lng = double.tryParse(wp['lng'].toString());
        if (lat != null && lng != null) {
          routePoints.add(LatLng(lat, lng));
        }
      }
    }
    routePoints.add(end);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(widget.trajet.nomTrajet, style: GoogleFonts.syne(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.black.withOpacity(0.4),
        elevation: 0,
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _busLocation ?? start,
              initialZoom: 14.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.edubus',
                tileBuilder: (context, tileWidget, tile) {
                  return ColorFiltered(
                    colorFilter: const ColorFilter.matrix([
                      -0.2126, -0.7152, -0.0722, 0, 255,
                      -0.2126, -0.7152, -0.0722, 0, 255,
                      -0.2126, -0.7152, -0.0722, 0, 255,
                      0, 0, 0, 1, 0,
                    ]),
                    child: tileWidget,
                  );
                },
              ),
              PolylineLayer<Object>(
                polylines: [
                  Polyline<Object>(
                    points: routePoints,
                    strokeWidth: 5.0,
                    color: const Color(0xFF3B82F6).withOpacity(0.8),
                    strokeCap: StrokeCap.round,
                    strokeJoin: StrokeJoin.round,
                  ),
                ],
              ),
              MarkerLayer(markers: markers),
            ],
          ),
          Positioned(
            top: 100,
            right: 16,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'zoom_in',
                  backgroundColor: const Color(0xFF1F2937),
                  foregroundColor: Colors.white,
                  onPressed: () => _mapController.move(_mapController.camera.center, _mapController.camera.zoom + 1),
                  child: const Icon(Icons.add),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'zoom_out',
                  backgroundColor: const Color(0xFF1F2937),
                  foregroundColor: Colors.white,
                  onPressed: () => _mapController.move(_mapController.camera.center, _mapController.camera.zoom - 1),
                  child: const Icon(Icons.remove),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'recenter',
                  backgroundColor: const Color(0xFF3B82F6),
                  foregroundColor: Colors.white,
                  onPressed: () {
                    if (_busLocation != null) {
                      _mapController.move(_busLocation!, 15.0);
                    } else {
                      _mapController.move(start, 13.0);
                    }
                  },
                  child: const Icon(Icons.my_location),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 24,
            left: 16,
            right: 16,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF243049)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 15)],
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: _mqttStatus == 'Connecté' ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _mqttStatus == 'Connecté' ? Icons.sensors : Icons.sensors_off,
                          color: _mqttStatus == 'Connecté' ? Colors.green : Colors.red,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Status MQTT: $_mqttStatus',
                        style: GoogleFonts.syne(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 15),
                    child: Divider(color: Color(0xFF243049), height: 1),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('DISTANCE', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10, letterSpacing: 1.2)),
                          const SizedBox(height: 4),
                          Text(
                            widget.trajet.distanceKm != null ? '${widget.trajet.distanceKm} km' : '--',
                            style: GoogleFonts.syne(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('VITESSE', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10, letterSpacing: 1.2)),
                          const SizedBox(height: 4),
                          Text(
                            _busSpeed != null ? '${_busSpeed!.toStringAsFixed(1)} km/h' : '0 km/h',
                            style: GoogleFonts.syne(color: const Color(0xFF06B6D4), fontWeight: FontWeight.w800, fontSize: 20),
                          ),
                        ],
                      ),
                      ElevatedButton(
                        onPressed: () async {
                            if (_mqtt.isConnected) {
                              final data = {
                                'busId': 'BUS-01',
                                'trajetId': widget.trajet.idTrajet,
                                'nomTrajet': widget.trajet.nomTrajet,
                                'depart_lat': widget.trajet.departLat,
                                'depart_lng': widget.trajet.departLng,
                                'arrivee_lat': widget.trajet.arriveeLat,
                                'arrivee_lng': widget.trajet.arriveeLng,
                                'waypoints': widget.trajet.waypoints,
                              };
                              
                              // 1. Envoyer via MQTT pour mise à jour instantanée
                              _mqtt.publish('edubus/active_trajet', jsonEncode(data));

                              // 2. Informer la base de données via API
                              try {
                                final url = Uri.parse('${widget.trajet.nomTrajet.contains('http') ? '' : ChauffeurSessionPage(apiBaseUrl: (context.findAncestorStateOfType<_ChauffeurSessionPageState>()?.apiBaseUrl)).apiBaseUrl}/api/start_trip.php');
                                // Correction pour récupérer l'URL de base correctement
                                final baseUrl = context.findAncestorStateOfType<_ChauffeurSessionPageState>()?.apiBaseUrl ?? 'http://localhost/edubus-admin';
                                
                                await http.post(
                                  Uri.parse('$baseUrl/api/start_trip.php'),
                                  headers: {'Content-Type': 'application/json'},
                                  body: jsonEncode({'trajetId': widget.trajet.idTrajet}),
                                );
                              } catch (e) {
                                // ignore DB update error, MQTT is primary for real-time
                              }

                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Trajet "${widget.trajet.nomTrajet}" démarré !'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Erreur: MQTT non connecté'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3B82F6),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        ),
                        child: Text(
                          'Démarrer',
                          style: GoogleFonts.syne(fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
