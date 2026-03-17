import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'eleve_models.dart';

abstract class EleveRepository {
  Future<List<EleveCourse>> fetchCourses({required String apiBaseUrl});
  Future<List<EleveQuiz>> fetchQuizzes({required String apiBaseUrl, int? idEleve});
  Future<List<EleveQuizAttempt>> fetchQuizHistory({required String apiBaseUrl, required int idEleve});
  Future<Map<String, dynamic>> submitQuizResult({
    required String apiBaseUrl,
    required int idQuiz,
    required int idEleve,
    required int score,
    required int total,
  });
}

class HttpEleveRepository implements EleveRepository {
  final http.Client _client;
  HttpEleveRepository({http.Client? client}) : _client = client ?? http.Client();

  @override
  Future<List<EleveCourse>> fetchCourses({required String apiBaseUrl}) async {
    final candidates = <Uri>[
      Uri.parse('$apiBaseUrl/api/cours.php'),
      Uri.parse('$apiBaseUrl/api/cours_list.php'),
      Uri.parse('$apiBaseUrl/api/get_cours.php'),
      Uri.parse('$apiBaseUrl/cours.php'),
    ];

    final jsonData = await _getFirstWorkingJson(candidates);
    final list = _extractList(jsonData, keys: const ['cours', 'data', 'items']);
    return list.map((m) => EleveCourse.fromJson(m)).toList();
  }

  @override
  Future<List<EleveQuiz>> fetchQuizzes({required String apiBaseUrl, int? idEleve}) async {
    if (idEleve == null || idEleve <= 0) {
      throw Exception('idEleve requis pour recuperer les quiz');
    }

    final assignedJson = await _getFirstWorkingJson([
      Uri.parse('$apiBaseUrl/api/quizzes.php?idEleve=$idEleve'),
      Uri.parse('$apiBaseUrl/api/quiz.php?idEleve=$idEleve'),
      Uri.parse('$apiBaseUrl/api/quiz_list.php?idEleve=$idEleve'),
      Uri.parse('$apiBaseUrl/api/quiz_eleve.php?idEleve=$idEleve'),
      Uri.parse('$apiBaseUrl/quiz.php?idEleve=$idEleve'),
    ]);
    final assignedList = _extractList(assignedJson, keys: const ['quiz', 'quizzes', 'data', 'items']);
    if (assignedList.isNotEmpty) {
      return assignedList.map((m) => EleveQuiz.fromJson(m)).toList();
    }

    final publishedJson = await _getFirstWorkingJson([
      Uri.parse('$apiBaseUrl/api/quizzes.php?idEleve=$idEleve&assignedOnly=0'),
      Uri.parse('$apiBaseUrl/api/quiz.php'),
      Uri.parse('$apiBaseUrl/api/quiz_list.php'),
      Uri.parse('$apiBaseUrl/api/get_quiz.php'),
      Uri.parse('$apiBaseUrl/quiz.php'),
    ]);
    final publishedList = _extractList(publishedJson, keys: const ['quiz', 'quizzes', 'data', 'items']);
    return publishedList.map((m) => EleveQuiz.fromJson(m)).toList();
  }

  @override
  Future<List<EleveQuizAttempt>> fetchQuizHistory({required String apiBaseUrl, required int idEleve}) async {
    final candidates = <Uri>[
      Uri.parse('$apiBaseUrl/api/quiz_history.php?idEleve=$idEleve'),
      Uri.parse('$apiBaseUrl/api/quiz.php?idEleve=$idEleve'),
      Uri.parse('$apiBaseUrl/api/quiz_list.php?idEleve=$idEleve'),
      Uri.parse('$apiBaseUrl/api/quiz_eleve.php?idEleve=$idEleve'),
      Uri.parse('$apiBaseUrl/quiz.php?idEleve=$idEleve'),
    ];

    final jsonData = await _getFirstWorkingJson(candidates);
    final list = _extractList(jsonData, keys: const ['quiz', 'quizzes', 'history', 'data', 'items']);
    return list.map((m) => EleveQuizAttempt.fromJson(m)).toList();
  }

  Future<Object> _getFirstWorkingJson(List<Uri> candidates) async {
    Object? lastError;
    for (final uri in candidates) {
      try {
        final r = await _client
            .get(uri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 12));

        if (r.statusCode == 404) continue;
        if (r.statusCode < 200 || r.statusCode >= 300) {
          lastError = 'HTTP ${r.statusCode}';
          continue;
        }

        final body = r.body.trim();
        if (body.isEmpty) {
          lastError = 'Réponse vide';
          continue;
        }

        final decoded = jsonDecode(body);
        if (decoded is Map) {
          final map = decoded.cast<String, dynamic>();
          final success = map['success'];
          final containsList = _hasAnyList(map, const ['cours', 'quiz', 'quizzes', 'history', 'data', 'items']);
          if (success == false && !containsList) {
            lastError = map['message'] ?? 'Réponse API invalide';
            continue;
          }
        }
        return decoded;
      } catch (e) {
        lastError = e;
        continue;
      }
    }

    final msg = 'Aucun endpoint trouvé pour cette ressource (${lastError ?? 'inconnu'})';
    throw Exception(msg);
  }

  List<Map<String, dynamic>> _extractList(Object jsonData, {required List<String> keys}) {
    if (jsonData is List) {
      return jsonData.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList();
    }
    if (jsonData is Map) {
      final map = jsonData.cast<String, dynamic>();
      for (final k in keys) {
        final v = map[k];
        if (v is List) {
          return v.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList();
        }
      }
      if (map['success'] == true && map['data'] is List) {
        final v = map['data'] as List;
        return v.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList();
      }
    }

    if (kDebugMode) {
      debugPrint('Unexpected JSON shape: $jsonData');
    }
    return <Map<String, dynamic>>[];
  }

  bool _hasAnyList(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      if (map[key] is List) {
        return true;
      }
    }
    return false;
  }

  @override
  Future<Map<String, dynamic>> submitQuizResult({
    required String apiBaseUrl,
    required int idQuiz,
    required int idEleve,
    required int score,
    required int total,
  }) async {
    final uri = Uri.parse('$apiBaseUrl/api/quiz-submit.php');
    final body = jsonEncode({
      'idQuiz': idQuiz,
      'idEleve': idEleve,
      'score': score,
      'total': total,
    });

    final r = await _client
        .post(uri, headers: const {'Content-Type': 'application/json', 'Accept': 'application/json'}, body: body)
        .timeout(const Duration(seconds: 15));

    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw Exception('Erreur serveur: HTTP ${r.statusCode}');
    }

    final decoded = jsonDecode(r.body);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw Exception('Réponse inattendue du serveur');
  }
}
