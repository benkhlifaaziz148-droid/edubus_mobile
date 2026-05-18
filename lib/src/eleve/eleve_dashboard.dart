import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import 'eleve_models.dart';
import 'eleve_session_controller.dart';
import 'quiz_play_screen.dart';
import 'eleve_map_screen.dart';

class EleveDashboard extends StatelessWidget {
  final EleveSessionController controller;

  const EleveDashboard({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    const surface2 = Color(0xFF1A2235);
    const accent = Color(0xFF3B82F6);
    const accent2 = Color(0xFF06B6D4);
    const purple1 = Color(0xFF8B5CF6);
    const purple2 = Color(0xFFD946EF);
    const green1 = Color(0xFF10B981);
    const green2 = Color(0xFF34D399);

    return ValueListenableBuilder<bool>(
      valueListenable: controller.loading,
      builder: (context, loading, child) {
        return ValueListenableBuilder<String?>(
          valueListenable: controller.error,
          builder: (context, error, child2) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (loading) const Padding(padding: EdgeInsets.only(bottom: 12), child: Text('Chargement...')),
                  if (!loading && error != null) ...[
                    Text(error, style: const TextStyle(color: Colors.red)),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    'Mon Espace',
                    style: GoogleFonts.syne(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: GridView.count(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 1.0,
                      children: [
                        _DashboardTile(
                          icon: Icons.book_outlined,
                          title: 'Cours',
                          subtitle: 'Consulter vos leçons',
                          gradient: const [accent, accent2],
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => _CoursesScreen(controller: controller),
                              ),
                            );
                          },
                        ),
                        _DashboardTile(
                          icon: Icons.quiz_outlined,
                          title: 'Quiz',
                          subtitle: 'Tester vos connaissances',
                          gradient: const [purple1, purple2],
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => _QuizzesScreen(controller: controller),
                              ),
                            );
                          },
                        ),
                        _DashboardTile(
                          icon: Icons.bar_chart_outlined,
                          title: 'Résultats',
                          subtitle: 'Historique des quiz',
                          gradient: const [green1, green2],
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => _HistoryScreen(controller: controller),
                              ),
                            );
                          },
                        ),
                        _DashboardTile(
                          icon: Icons.map_outlined,
                          title: 'Localisation Bus',
                          subtitle: 'Suivre le trajet',
                          gradient: const [Color(0xFFF59E0B), Color(0xFFFBBF24)],
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const EleveMapScreen(),
                              ),
                            );
                          },
                        ),
                        _DashboardTile(
                          icon: Icons.person_outline,
                          title: 'Profil',
                          subtitle: 'Mon compte',
                          gradient: const [surface2, surface2],
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Espace profil bientôt disponible')),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _DashboardTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color> gradient;
  final VoidCallback? onTap;

  const _DashboardTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const border = Color(0xFF243049);

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: border),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
          boxShadow: [
            BoxShadow(
              color: gradient.first.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 28, color: Colors.white),
            ),
            const Spacer(),
            Text(
              title,
              style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _CoursesScreen extends StatelessWidget {
  final EleveSessionController controller;
  const _CoursesScreen({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes Cours')),
      backgroundColor: const Color(0xFF0F172A), // Dark slate background
      body: ValueListenableBuilder<List<EleveCourse>>(
        valueListenable: controller.courses,
        builder: (context, list, _) {
          if (list.isEmpty) {
            return const Center(
              child: Text(
                'Aucun cours disponible',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 0.85, 
            ),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final c = list[index];
              return _CourseCard(
                course: c,
                apiBaseUrl: controller.apiBaseUrl,
              );
            },
          );
        },
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  final EleveCourse course;
  final String apiBaseUrl;

  const _CourseCard({
    required this.course,
    required this.apiBaseUrl,
  });

  @override
  Widget build(BuildContext context) {
    final isPdf = course.fichier.toLowerCase().endsWith('.pdf');
    // Using a nice blue-indigo gradient for the top banner
    const bannerGradient = LinearGradient(
      colors: [Color(0xFF3B82F6), Color(0xFF6366F1)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return InkWell(
      onTap: () async => _openCourse(context),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B), // Card surface color
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF334155)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Banner
            Container(
              height: 60,
              decoration: const BoxDecoration(
                gradient: bannerGradient,
              ),
              padding: const EdgeInsets.all(12),
              alignment: Alignment.topLeft,
              child: Icon(
                isPdf ? Icons.picture_as_pdf : Icons.insert_drive_file,
                color: Colors.white,
                size: 28,
              ),
            ),
            // Bottom Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.titre,
                      style: GoogleFonts.syne(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      course.typeContenu,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: const [
                        Icon(Icons.more_vert, color: Color(0xFF94A3B8), size: 18),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCourse(BuildContext context) async {
    final rawFile = course.fichier.trim();
    if (rawFile.isEmpty) {
      _showMessage(context, 'Lien du cours indisponible');
      return;
    }
    if (rawFile.startsWith('firebase:')) {
      _showMessage(context, 'Ce cours ne contient pas encore de fichier ouvrable');
      return;
    }

    final uris = _resolveCourseUris(rawFile);
    if (uris.isEmpty) {
      _showMessage(context, 'Impossible de construire le lien du cours');
      return;
    }

    Uri? lastTried;
    for (final candidate in uris) {
      lastTried = candidate;
      try {
        final opened = await launchUrl(candidate, mode: LaunchMode.externalApplication);
        if (opened) {
          return;
        }
      } catch (_) {
        // Ignore and continue trying the next candidate URL.
      }
    }

    if (!context.mounted) return;
    if (lastTried != null) {
      _showMessage(context, 'Ouverture impossible: ${lastTried.toString()}');
    } else {
      _showMessage(context, 'Lien du cours introuvable');
    }
  }

  List<Uri> _resolveCourseUris(String rawFile) {
    final direct = Uri.tryParse(rawFile);
    if (direct != null && direct.hasScheme) {
      return <Uri>[direct];
    }

    final rawLower = rawFile.toLowerCase();
    if (rawLower.startsWith('www.') || rawLower.contains('.com') || rawLower.contains('.net')) {
      final withScheme = Uri.tryParse('https://$rawFile');
      if (withScheme != null) {
        return <Uri>[withScheme];
      }
    }

    String urlBaseString = apiBaseUrl;
    if (!urlBaseString.endsWith('/')) {
      urlBaseString += '/'; // Force directory resolution
    }

    final base = Uri.tryParse(urlBaseString);
    if (base == null) {
      return const <Uri>[];
    }

    final cleaned = rawFile.startsWith('/') ? rawFile.substring(1) : rawFile;
    final candidates = <Uri>[
      base.resolve('uploads/cours/$cleaned'),
      base.resolve('uploads/$cleaned'),
      base.resolve('api/uploads/cours/$cleaned'),
      base.resolve('api/uploads/$cleaned'),
      base.resolve('files/$cleaned'),
      base.resolve(cleaned),
    ];

    return candidates.toSet().toList();
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _QuizzesScreen extends StatelessWidget {
  final EleveSessionController controller;
  const _QuizzesScreen({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quiz')),
      body: ValueListenableBuilder<List<EleveQuiz>>(
        valueListenable: controller.quizzes,
        builder: (context, list, _) {
          if (list.isEmpty) {
            return const Center(child: Text('Aucun quiz disponible'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final q = list[index];
              final hasQuestions = q.questions.isNotEmpty;
              final isCompleted = q.assignmentStatus == 'completed';
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: hasQuestions && !isCompleted
                    ? () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => QuizPlayScreen(
                              quiz: q,
                              controller: controller,
                            ),
                          ),
                        )
                    : null,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A2235),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF243049)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? const Color(0xFF10B981).withValues(alpha: 0.2)
                              : const Color(0xFF8B5CF6).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isCompleted ? Icons.check_circle : Icons.quiz,
                          color: isCompleted
                              ? const Color(0xFF10B981)
                              : const Color(0xFF8B5CF6),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              q.nomQuiz,
                              style: GoogleFonts.syne(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isCompleted
                                  ? 'Déjà terminé'
                                  : '${q.questions.length} question${q.questions.length > 1 ? 's' : ''}',
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (hasQuestions && !isCompleted)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF8B5CF6),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Commencer',
                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        )
                      else if (isCompleted)
                        const Icon(Icons.check, color: Color(0xFF10B981))
                      else
                        const Text(
                          'Vide',
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _HistoryScreen extends StatelessWidget {
  final EleveSessionController controller;
  const _HistoryScreen({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Résultats')),
      body: ValueListenableBuilder<List<EleveQuizAttempt>>(
        valueListenable: controller.quizHistory,
        builder: (context, list, _) {
          if (list.isEmpty) {
            return const Center(child: Text('Aucun historique'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final h = list[index];
              final hasScore = h.score != null && h.total != null && h.total! > 0;
              final percentage = hasScore ? (h.score! / h.total! * 100).round() : null;
              final passed = percentage != null && percentage >= 50;

              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A2235),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF243049)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: passed
                            ? const Color(0xFF10B981).withValues(alpha: 0.2)
                            : const Color(0xFFEF4444).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: hasScore
                          ? Text(
                              '$percentage%',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: passed
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFFEF4444),
                              ),
                            )
                          : const Icon(Icons.bar_chart, color: Color(0xFF94A3B8)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            h.nomQuiz,
                            style: GoogleFonts.syne(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            hasScore
                                ? 'Score: ${h.score}/${h.total}'
                                : 'Terminé',
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 13,
                            ),
                          ),
                          if (h.completedAt != null) ...[                           
                            const SizedBox(height: 2),
                            Text(
                              'Le ${h.completedAt!.day.toString().padLeft(2, '0')}/${h.completedAt!.month.toString().padLeft(2, '0')}/${h.completedAt!.year}',
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (hasScore)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: passed
                              ? const Color(0xFF10B981).withValues(alpha: 0.15)
                              : const Color(0xFFEF4444).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          passed ? 'Réussi' : 'Échoué',
                          style: TextStyle(
                            color: passed
                                ? const Color(0xFF10B981)
                                : const Color(0xFFEF4444),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
