import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'eleve_models.dart';
import 'eleve_repository.dart';
class EleveSessionController {
  final EleveRepository _repo;

  final ValueNotifier<bool> loading = ValueNotifier<bool>(false);
  final ValueNotifier<String?> error = ValueNotifier<String?>(null);

  final ValueNotifier<List<EleveCourse>> courses = ValueNotifier<List<EleveCourse>>(<EleveCourse>[]);
  final ValueNotifier<List<EleveQuiz>> quizzes = ValueNotifier<List<EleveQuiz>>(<EleveQuiz>[]);
  final ValueNotifier<List<EleveQuizAttempt>> quizHistory = ValueNotifier<List<EleveQuizAttempt>>(<EleveQuizAttempt>[]);

  bool _started = false;
  late String _apiBaseUrl;
  late int _idEleve;
  EleveSessionController({EleveRepository? repo})
      : _repo = repo ?? HttpEleveRepository();

  Future<void> start({required int idEleve, required String apiBaseUrl}) async {
    _idEleve = idEleve;
    _apiBaseUrl = apiBaseUrl;

    if (_started) return;
    _started = true;
    await refresh();
  }

  Future<void> stop() async {
    _started = false;
  }

  Future<void> refresh() async {
    if (loading.value) return;
    loading.value = true;
    error.value = null;

    final errors = <String>[];

    try {
      final fetchedCourses = await _repo.fetchCourses(apiBaseUrl: _apiBaseUrl);
      courses.value = fetchedCourses;
    } catch (e) {
      courses.value = <EleveCourse>[];
      errors.add('Cours: $e');
    }

    try {
      final fetchedQuizzes = await _repo.fetchQuizzes(
        apiBaseUrl: _apiBaseUrl,
        idEleve: _idEleve > 0 ? _idEleve : null,
      );
      quizzes.value = fetchedQuizzes;
    } catch (e) {
      quizzes.value = <EleveQuiz>[];
      errors.add('Quiz: $e');
    }

    try {
      if (_idEleve > 0) {
        final history = await _repo.fetchQuizHistory(apiBaseUrl: _apiBaseUrl, idEleve: _idEleve);
        quizHistory.value = history;
      } else {
        quizHistory.value = <EleveQuizAttempt>[];
      }
    } catch (e) {
      quizHistory.value = <EleveQuizAttempt>[];
      errors.add('Historique: $e');
    } finally {
      error.value = errors.isEmpty ? null : errors.join('\n');
      loading.value = false;
    }
  }

  String get apiBaseUrl => _apiBaseUrl;
  int get idEleve => _idEleve;



  Future<Map<String, dynamic>> submitQuiz({
    required int idQuiz,
    required int score,
    required int total,
  }) async {
    final result = await _repo.submitQuizResult(
      apiBaseUrl: _apiBaseUrl,
      idQuiz: idQuiz,
      idEleve: _idEleve,
      score: score,
      total: total,
    );
    // Refresh history after submission
    await refresh();
    return result;
  }

  void dispose() {
    loading.dispose();
    error.dispose();
    courses.dispose();
    quizzes.dispose();
    quizHistory.dispose();
  }
}
