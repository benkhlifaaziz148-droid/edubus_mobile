class EleveCourse {
  final int idCours;
  final String titre;
  final String? description;
  final String typeContenu;
  final String fichier;
  final DateTime? dateAjout;

  const EleveCourse({
    required this.idCours,
    required this.titre,
    required this.typeContenu,
    required this.fichier,
    this.description,
    this.dateAjout,
  });

  factory EleveCourse.fromJson(Map<String, dynamic> json) {
    final id = json['idCours'] is int ? json['idCours'] as int : int.tryParse('${json['idCours']}') ?? 0;
    final dateRaw = (json['dateAjout'] ?? json['date'] ?? json['created_at'] ?? '').toString().trim();
    final date = dateRaw.isEmpty ? null : DateTime.tryParse(dateRaw.replaceFirst(' ', 'T'));
    return EleveCourse(
      idCours: id,
      titre: (json['titre'] ?? '').toString(),
      description: (json['description'] ?? '').toString().isEmpty ? null : (json['description'] ?? '').toString(),
      typeContenu: (json['typeContenu'] ?? json['type'] ?? '').toString(),
      fichier: (json['fichier'] ?? json['file'] ?? '').toString(),
      dateAjout: date,
    );
  }
}

class QuizQuestion {
  final String type;
  final String question;
  final List<String> choices;
  final int answerIndex;
  final String? explanation;

  const QuizQuestion({
    required this.type,
    required this.question,
    required this.choices,
    required this.answerIndex,
    this.explanation,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final choicesRaw = json['choices'] ?? json['options'];
    final choices = choicesRaw is List
        ? choicesRaw.map((e) => e.toString()).toList()
        : <String>[];
        
    int ansIndex = json['answer_index'] is int
        ? json['answer_index'] as int
        : int.tryParse('${json['answer_index']}') ?? -1;
        
    if (ansIndex == -1 && json.containsKey('reponse_correcte')) {
      ansIndex = choices.indexOf(json['reponse_correcte'].toString());
    }
    if (ansIndex < 0) ansIndex = 0; // fallback

    return QuizQuestion(
      type: (json['type'] ?? 'mcq').toString(),
      question: (json['question'] ?? '').toString(),
      choices: choices,
      answerIndex: ansIndex,
      explanation: json['explanation']?.toString(),
    );
  }
}

class EleveQuiz {
  final int idQuiz;
  final String nomQuiz;
  final String? description;
  final String? status;
  final String? assignmentStatus;
  final List<QuizQuestion> questions;

  const EleveQuiz({
    required this.idQuiz,
    required this.nomQuiz,
    required this.questions,
    this.description,
    this.status,
    this.assignmentStatus,
  });

  factory EleveQuiz.fromJson(Map<String, dynamic> json) {
    final idRaw = json['idquiz'] ?? json['idQuiz'] ?? json['quiz_id'];

    final questionsRaw = json['questions'];
    final List<QuizQuestion> questions;
    if (questionsRaw is Map) {
      final inner = questionsRaw['questions'];
      if (inner is List) {
        questions = inner
            .whereType<Map>()
            .map((m) => QuizQuestion.fromJson(m.cast<String, dynamic>()))
            .toList();
      } else {
        questions = [];
      }
    } else if (questionsRaw is List) {
      questions = questionsRaw
          .whereType<Map>()
          .map((m) => QuizQuestion.fromJson(m.cast<String, dynamic>()))
          .toList();
    } else {
      questions = [];
    }

    return EleveQuiz(
      idQuiz: idRaw is int ? idRaw : int.tryParse('$idRaw') ?? 0,
      nomQuiz: (json['nomQuiz'] ?? json['nom_quiz'] ?? json['title'] ?? json['titre'] ?? '').toString(),
      description: json['description']?.toString(),
      status: json['status']?.toString(),
      assignmentStatus: (json['assignment_status'] ?? json['assignmentStatus'])?.toString(),
      questions: questions,
    );
  }
}

class EleveQuizAttempt {
  final int idQuiz;
  final String nomQuiz;
  final int? score;
  final int? total;
  final int idEleve;
  final DateTime? completedAt;

  const EleveQuizAttempt({
    required this.idQuiz,
    required this.nomQuiz,
    required this.idEleve,
    this.score,
    this.total,
    this.completedAt,
  });

  factory EleveQuizAttempt.fromJson(Map<String, dynamic> json) {
    final idRaw = json['idquiz'] ?? json['idQuiz'] ?? json['quiz_id'];
    final idEleveRaw = json['idEleve'] ?? json['eleve_id'];
    final scoreRaw = json['score'] ?? json['note'];
    final totalRaw = json['total'];
    final dateRaw = (json['completed_at'] ?? json['completedAt'] ?? '').toString().trim();
    return EleveQuizAttempt(
      idQuiz: idRaw is int ? idRaw : int.tryParse('$idRaw') ?? 0,
      nomQuiz: (json['nomQuiz'] ?? json['nom_quiz'] ?? json['title'] ?? json['titre'] ?? '').toString(),
      score: scoreRaw is int ? scoreRaw : int.tryParse('$scoreRaw'),
      total: totalRaw is int ? totalRaw : int.tryParse('$totalRaw'),
      idEleve: idEleveRaw is int ? idEleveRaw : int.tryParse('$idEleveRaw') ?? 0,
      completedAt: dateRaw.isEmpty ? null : DateTime.tryParse(dateRaw.replaceFirst(' ', 'T')),
    );
  }
}
