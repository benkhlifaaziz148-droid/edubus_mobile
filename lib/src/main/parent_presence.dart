part of 'package:edubus/main.dart';

class ParentPresenceScreen extends StatefulWidget {
  final int parentId;
  final String apiBaseUrl;

  const ParentPresenceScreen({
    super.key,
    required this.parentId,
    required this.apiBaseUrl,
  });

  @override
  State<ParentPresenceScreen> createState() => _ParentPresenceScreenState();
}

class _ParentPresenceScreenState extends State<ParentPresenceScreen> {
  bool _loading = true;
  String? _error;
  String? _debugDetails;
  DateTime _selectedDate = DateTime.now();
  List<_PresenceChild> _children = [];
  _PresenceSummary _summary = const _PresenceSummary(
    total: 0,
    present: 0,
    absent: 0,
    pending: 0,
    yearAbsenceTotal: 0,
  );

  @override
  void initState() {
    super.initState();
    _fetchPresence();
  }

  bool get _isSelectedDateToday {
    final now = DateTime.now();
    return now.year == _selectedDate.year &&
        now.month == _selectedDate.month &&
        now.day == _selectedDate.day;
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  String _formatDateLabel(DateTime date) {
    const months = [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Choisir un jour de présence',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = picked;
    });
    await _fetchPresence();
  }

  Future<void> _fetchPresence() async {
    setState(() {
      _loading = true;
      _error = null;
      _debugDetails = null;
    });

    final dateValue = _formatDate(_selectedDate);
    final candidates = <Uri>[
      Uri.parse(
        '${widget.apiBaseUrl}/api/presence.php?idParent=${widget.parentId}&date=$dateValue',
      ),
    ];

    for (final uri in candidates) {
      try {
        final response = await http
            .get(uri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 12));
        if (response.statusCode != 200) {
          final details = _extractErrorMessage(response.body);
          _debugDetails ??=
              'HTTP ${response.statusCode} at ${uri.toString()}'
              '${details.isNotEmpty ? ' — $details' : ''}';
          continue;
        }
        final decoded = jsonDecode(response.body);
        final parsed = _parsePayload(decoded);
        if (parsed == null) {
          _debugDetails ??=
              'Payload non reconnu at ${uri.toString()}';
          continue;
        }

        setState(() {
          _children = parsed.children;
          _summary = parsed.summary;
          _loading = false;
        });
        return;
      } catch (e) {
        _debugDetails ??= 'Erreur: $e';
        continue;
      }
    }

    setState(() {
      _loading = false;
      _error = 'Impossible de charger la présence';
    });
  }

  String _extractErrorMessage(String body) {
    if (body.isEmpty) return '';
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['message'] is String) {
        return decoded['message'] as String;
      }
      if (decoded is Map && decoded['details'] is String) {
        return decoded['details'] as String;
      }
    } catch (_) {
      return body.length > 160 ? body.substring(0, 160) : body;
    }
    return '';
  }

  _PresencePayload? _parsePayload(Object decoded) {
    if (decoded is Map) {
      final map = decoded.cast<String, dynamic>();
      final children = _extractChildren(
        map,
        absentByDefault: !_isSelectedDateToday,
      );
      final summary = _extractSummary(map, children);
      if (children.isNotEmpty || summary.total > 0 || _hasPresenceList(map)) {
        return _PresencePayload(children: children, summary: summary);
      }
    }
    if (decoded is List) {
      final children = decoded
          .whereType<Map>()
          .map(
            (m) => _PresenceChild.fromJson(
              m.cast<String, dynamic>(),
              absentByDefault: !_isSelectedDateToday,
            ),
          )
          .toList();
      if (children.isEmpty) return null;
      return _PresencePayload(
        children: children,
        summary: _PresenceSummary.fromChildren(children),
      );
    }
    return null;
  }

  bool _hasPresenceList(Map<String, dynamic> map) {
    for (final key in ['children', 'data', 'items', 'presence', 'eleves']) {
      if (map.containsKey(key) && map[key] is List) {
        return true;
      }
    }
    return map['success'] == true && map.containsKey('items');
  }

  List<_PresenceChild> _extractChildren(
    Map<String, dynamic> map, {
    required bool absentByDefault,
  }) {
    for (final key in ['children', 'data', 'items', 'presence', 'eleves']) {
      final raw = map[key];
      if (raw is List) {
        final list = raw
            .whereType<Map>()
            .map(
              (m) => _PresenceChild.fromJson(
                m.cast<String, dynamic>(),
                absentByDefault: absentByDefault,
              ),
            )
            .toList();
        if (list.isNotEmpty) return list;
      }
    }
    final single = map['child'];
    if (single is Map) {
      return [
        _PresenceChild.fromJson(
          single.cast<String, dynamic>(),
          absentByDefault: absentByDefault,
        ),
      ];
    }
    return const <_PresenceChild>[];
  }

  _PresenceSummary _extractSummary(
    Map<String, dynamic> map,
    List<_PresenceChild> children,
  ) {
    final rawSummary = map['summary'];
    if (rawSummary is Map) {
      return _PresenceSummary(
        total: _parseInt(rawSummary['total']) ?? children.length,
        present:
            _parseInt(rawSummary['present']) ??
            _parseInt(rawSummary['presentCount']) ??
            0,
        absent:
            _parseInt(rawSummary['absent']) ??
            _parseInt(rawSummary['absentCount']) ??
            0,
        pending:
            _parseInt(rawSummary['pending']) ??
            _parseInt(rawSummary['pendingCount']) ??
            0,
        yearAbsenceTotal:
            _parseInt(rawSummary['yearAbsenceTotal']) ??
            _parseInt(rawSummary['year_absence_total']) ??
            _parseInt(rawSummary['yearAbsence']) ??
            0,
      );
    }

    return _PresenceSummary.fromChildren(children);
  }

  int? _parseInt(Object? value) {
    if (value is int) return value;
    return int.tryParse('$value');
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF0A0E1A);
    const surface = Color(0xFF111827);
    const border = Color(0xFF243049);
    const accent = Color(0xFF3B82F6);
    const green = Color(0xFF10B981);
    const red = Color(0xFFEF4444);
    const amber = Color(0xFFF59E0B);
    const text2 = Color(0xFF94A3B8);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text(
          'Présence',
          style: GoogleFonts.syne(fontWeight: FontWeight.w700),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _children.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.fact_check_outlined,
                    color: accent,
                    size: 54,
                  ),
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: text2)),
                  if (_debugDetails != null) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        _debugDetails!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: text2, fontSize: 12),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _fetchPresence,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _fetchPresence,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0F172A), Color(0xFF111827)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: border),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.16),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [accent, Color(0xFF06B6D4)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.how_to_reg_rounded,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Suivi présence',
                                    style: GoogleFonts.syne(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Vue consolidée des arrivées et départs',
                                    style: TextStyle(color: text2),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.04),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Jour sélectionné',
                                      style: TextStyle(
                                        color: Color(0xFFCBD5E1),
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _formatDateLabel(_selectedDate),
                                      style: GoogleFonts.syne(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton.icon(
                              onPressed: _pickDate,
                              icon: const Icon(Icons.calendar_month_rounded),
                              label: const Text('Calendrier'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _StatChip(
                              label: 'Total',
                              value: _summary.total.toString(),
                              color: accent,
                            ),
                            _StatChip(
                              label: 'Présents',
                              value: _summary.present.toString(),
                              color: green,
                            ),
                            _StatChip(
                              label: 'Absents',
                              value: _summary.absent.toString(),
                              color: red,
                            ),
                            _StatChip(
                              label: 'Absence année',
                              value: _summary.yearAbsenceTotal.toString(),
                              color: red,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_children.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: border),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.event_busy_outlined,
                            color: text2,
                            size: 48,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Aucune donnée de présence',
                            style: TextStyle(color: text2),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Pour un jour sélectionné, les élèves sans pointage sont affichés absent.',
                            style: TextStyle(color: text2, fontSize: 12),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._children.map(
                      (child) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _PresenceCard(child: child),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _PresenceCard extends StatelessWidget {
  final _PresenceChild child;

  const _PresenceCard({required this.child});

  @override
  Widget build(BuildContext context) {
    const surface = Color(0xFF111827);
    const border = Color(0xFF243049);
    const text2 = Color(0xFF94A3B8);
    final statusColor = switch (child.status) {
      _PresenceStatus.present => const Color(0xFF10B981),
      _PresenceStatus.absent => const Color(0xFFEF4444),
      _PresenceStatus.pending => const Color(0xFFF59E0B),
    };

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(child.icon, color: statusColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  child.fullName,
                  style: GoogleFonts.syne(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (child.classe.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    child.classe,
                    style: const TextStyle(color: text2, fontSize: 12),
                  ),
                ],
                if (child.bus.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    child.bus,
                    style: const TextStyle(color: text2, fontSize: 12),
                  ),
                ],
                if (child.lastEvent.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    child.lastEvent,
                    style: const TextStyle(color: text2, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              child.statusLabel,
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _PresenceChild {
  final int idEleve;
  final String nom;
  final String prenom;
  final String classe;
  final String bus;
  final _PresenceStatus status;
  final String lastEvent;

  const _PresenceChild({
    required this.idEleve,
    required this.nom,
    required this.prenom,
    required this.classe,
    required this.bus,
    required this.status,
    required this.lastEvent,
  });

  String get fullName {
    final label = [
      prenom,
      nom,
    ].where((part) => part.trim().isNotEmpty).join(' ').trim();
    return label.isEmpty ? 'Élève #$idEleve' : label;
  }

  String get statusLabel => switch (status) {
    _PresenceStatus.present => 'Présent',
    _PresenceStatus.absent => 'Absence totale',
    _PresenceStatus.pending => 'Absence totale',
  };

  IconData get icon => switch (status) {
    _PresenceStatus.present => Icons.check_circle_outline,
    _PresenceStatus.absent => Icons.cancel_outlined,
    _PresenceStatus.pending => Icons.schedule_outlined,
  };

  factory _PresenceChild.fromJson(
    Map<String, dynamic> json, {
    required bool absentByDefault,
  }) {
    final rawName = (json['name'] ?? json['full_name'] ?? '').toString().trim();
    final montee =
      (json['heureMontee'] ?? json['heure_montee'] ?? json['check_in'] ?? '')
        .toString()
        .trim();
    final descente =
      (json['heureDescente'] ??
          json['heure_descente'] ??
          json['check_out'] ??
          '')
        .toString()
        .trim();
    final formattedEventParts = <String>[];
    if (montee.isNotEmpty) {
      formattedEventParts.add('Montée: $montee');
    }
    if (descente.isNotEmpty) {
      formattedEventParts.add('Descente: $descente');
    }
    final formattedEvent = formattedEventParts.join(' • ');
    final idRaw = json['idEleve'] ?? json['eleve_id'] ?? json['id'];
    final statusRaw =
        (json['status'] ?? json['statut'] ?? json['presence_status'] ?? '')
            .toString()
            .toLowerCase();
    final lastEvent =
      formattedEvent.isNotEmpty
        ? formattedEvent
        : (json['lastEvent'] ??
            json['event'] ??
            json['date'] ??
            json['created_at'] ??
            json['updated_at'] ??
            '')
          .toString();
    final nom =
      rawName.isNotEmpty
        ? rawName
        : (json['nom'] ?? json['nomeleve'] ?? json['last_name'] ?? '')
          .toString();
    final prenom =
      rawName.isNotEmpty
        ? ''
        : (json['prenom'] ?? json['prenomeleve'] ?? json['first_name'] ?? '')
          .toString();
    return _PresenceChild(
      idEleve: idRaw is int ? idRaw : int.tryParse('$idRaw') ?? 0,
      nom: nom,
      prenom: prenom,
      classe: (json['classe'] ?? json['class'] ?? json['classe_name'] ?? '')
        .toString(),
      bus: (json['bus'] ?? json['numbus'] ?? '').toString(),
      status: _presenceStatusFromRaw(
        statusRaw,
        absentByDefault: absentByDefault,
      ),
      lastEvent: lastEvent,
    );
  }
}

enum _PresenceStatus { present, absent, pending }

_PresenceStatus _presenceStatusFromRaw(
  String raw, {
  required bool absentByDefault,
}) {
  final value = raw.trim().toLowerCase();
  if (value.contains('present') ||
      value.contains('arrive') ||
      value.contains('in')) {
    return _PresenceStatus.present;
  }
  if (value.contains('absent') ||
      value.contains('pending') ||
      value.contains('out') ||
      value.contains('depart')) {
    return _PresenceStatus.absent;
  }
  return _PresenceStatus.absent;
}

class _PresenceSummary {
  final int total;
  final int present;
  final int absent;
  final int pending;
  final int yearAbsenceTotal;

  const _PresenceSummary({
    required this.total,
    required this.present,
    required this.absent,
    required this.pending,
    required this.yearAbsenceTotal,
  });

  factory _PresenceSummary.fromChildren(List<_PresenceChild> children) {
    final present = children
        .where((child) => child.status == _PresenceStatus.present)
        .length;
    final absent = children
        .where((child) => child.status == _PresenceStatus.absent)
        .length;
    return _PresenceSummary(
      total: children.length,
      present: present,
      absent: absent,
      pending: 0,
      yearAbsenceTotal: 0,
    );
  }
}

class _PresencePayload {
  final List<_PresenceChild> children;
  final _PresenceSummary summary;

  const _PresencePayload({required this.children, required this.summary});
}
