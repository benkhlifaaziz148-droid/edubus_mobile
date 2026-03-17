part of 'package:edubus/main.dart';

class ParentQuizResultsScreen extends StatefulWidget {
  final int parentId;
  final String apiBaseUrl;
  const ParentQuizResultsScreen({
    super.key,
    required this.parentId,
    required this.apiBaseUrl,
  });

  @override
  State<ParentQuizResultsScreen> createState() =>
      _ParentQuizResultsScreenState();
}

class _ParentQuizResultsScreenState extends State<ParentQuizResultsScreen> {
  bool _loading = true;
  String? _error;
  List<_ChildQuizData> _children = [];

  @override
  void initState() {
    super.initState();
    _fetchResults();
  }

  Future<void> _fetchResults() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final candidates = [
      '${widget.apiBaseUrl}/api/parent_quiz_results.php?idParent=${widget.parentId}',
      '${widget.apiBaseUrl}/parent_quiz_results.php?idParent=${widget.parentId}',
    ];

    for (final url in candidates) {
      try {
        final resp = await http.get(Uri.parse(url));
        if (resp.statusCode != 200) continue;
        final body = json.decode(resp.body);
        if (body is! Map || body['success'] != true) continue;
        final childrenRaw = body['children'];
        if (childrenRaw is! List) continue;

        final parsed = <_ChildQuizData>[];
        for (final c in childrenRaw) {
          if (c is! Map) continue;
          final results = <_QuizResult>[];
          final rList = c['results'];
          if (rList is List) {
            for (final r in rList) {
              if (r is! Map) continue;
              results.add(_QuizResult(
                idQuiz: r['idQuiz'] is int
                    ? r['idQuiz']
                    : int.tryParse('${r['idQuiz']}') ?? 0,
                nomQuiz: (r['nomQuiz'] ?? '').toString(),
                score: r['score'] is int
                    ? r['score']
                    : int.tryParse('${r['score']}') ?? 0,
                total: r['total'] is int
                    ? r['total']
                    : int.tryParse('${r['total']}') ?? 0,
                completedAt: r['completed_at']?.toString(),
              ));
            }
          }
          parsed.add(_ChildQuizData(
            idEleve: c['idEleve'] is int
                ? c['idEleve']
                : int.tryParse('${c['idEleve']}') ?? 0,
            nom: (c['nom'] ?? '').toString(),
            prenom: (c['prenom'] ?? '').toString(),
            classe: (c['classe'] ?? '').toString(),
            results: results,
          ));
        }

        setState(() {
          _children = parsed;
          _loading = false;
        });
        return;
      } catch (_) {
        continue;
      }
    }

    setState(() {
      _loading = false;
      _error = _children.isEmpty ? 'Impossible de charger les résultats' : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF0A0E1A);
    const surface = Color(0xFF111827);
    const accent = Color(0xFF3B82F6);
    const green = Color(0xFF10B981);
    const red = Color(0xFFEF4444);
    const text2 = Color(0xFF94A3B8);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text('Résultats Quiz',
            style: GoogleFonts.syne(fontWeight: FontWeight.w700)),
        backgroundColor: surface,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline, color: red, size: 48),
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: text2)),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _fetchResults,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Réessayer'),
                      ),
                    ],
                  ),
                )
              : _children.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.quiz_outlined,
                              color: text2.withValues(alpha: 0.5), size: 64),
                          const SizedBox(height: 12),
                          const Text(
                            'Aucun résultat de quiz',
                            style: TextStyle(color: text2, fontSize: 16),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Vos enfants n\'ont pas encore complété de quiz',
                            style: TextStyle(color: text2, fontSize: 13),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _fetchResults,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _children.length,
                        itemBuilder: (ctx, i) {
                          final child = _children[i];
                          return _buildChildCard(
                              child, surface, accent, green, red, text2);
                        },
                      ),
                    ),
    );
  }

  Widget _buildChildCard(_ChildQuizData child, Color surface, Color accent,
      Color green, Color red, Color text2) {
    // Calculate average
    int totalScore = 0, totalMax = 0;
    for (final r in child.results) {
      totalScore += r.score;
      totalMax += r.total;
    }
    final avgPct = totalMax > 0 ? (totalScore / totalMax * 100).round() : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF243049)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Child header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              gradient: LinearGradient(
                colors: [accent.withValues(alpha: 0.15), surface],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      '${child.prenom.isNotEmpty ? child.prenom[0] : ''}${child.nom.isNotEmpty ? child.nom[0] : ''}',
                      style: GoogleFonts.syne(
                          color: accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${child.prenom} ${child.nom}',
                        style: GoogleFonts.syne(
                            fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                      if (child.classe.isNotEmpty)
                        Text(child.classe,
                            style:
                                TextStyle(color: text2, fontSize: 12)),
                    ],
                  ),
                ),
                // Average badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: (avgPct >= 50 ? green : red)
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Moy: $avgPct%',
                    style: TextStyle(
                      color: avgPct >= 50 ? green : red,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Results list
          ...child.results.map((r) {
            final pct = r.total > 0 ? (r.score / r.total * 100).round() : 0;
            final passed = pct >= 50;
            String dateStr = '';
            if (r.completedAt != null && r.completedAt!.isNotEmpty) {
              final dt = DateTime.tryParse(
                  r.completedAt!.replaceFirst(' ', 'T'));
              if (dt != null) {
                dateStr =
                    '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
              }
            }
            return Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: Color(0xFF243049), width: 0.5),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    passed ? Icons.check_circle : Icons.cancel,
                    size: 20,
                    color: passed ? green : red,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.nomQuiz,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        if (dateStr.isNotEmpty)
                          Text(dateStr,
                              style: TextStyle(
                                  color: text2, fontSize: 11)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Score
                  Text(
                    '${r.score}/${r.total}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(width: 8),
                  // Percentage badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color:
                          (passed ? green : red).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$pct%',
                      style: TextStyle(
                        color: passed ? green : red,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ChildQuizData {
  final int idEleve;
  final String nom;
  final String prenom;
  final String classe;
  final List<_QuizResult> results;

  const _ChildQuizData({
    required this.idEleve,
    required this.nom,
    required this.prenom,
    required this.classe,
    required this.results,
  });
}

class _QuizResult {
  final int idQuiz;
  final String nomQuiz;
  final int score;
  final int total;
  final String? completedAt;

  const _QuizResult({
    required this.idQuiz,
    required this.nomQuiz,
    required this.score,
    required this.total,
    this.completedAt,
  });
}
