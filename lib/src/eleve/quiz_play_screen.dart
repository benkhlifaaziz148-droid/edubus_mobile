import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'eleve_models.dart';
import 'eleve_session_controller.dart';

class QuizPlayScreen extends StatefulWidget {
  final EleveQuiz quiz;
  final EleveSessionController controller;

  const QuizPlayScreen({
    super.key,
    required this.quiz,
    required this.controller,
  });

  @override
  State<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends State<QuizPlayScreen> {
  int _currentIndex = 0;
  final Map<int, int> _answers = {};
  bool _submitted = false;
  bool _submitting = false;
  int _score = 0;
  String? _submitError;

  List<QuizQuestion> get _questions => widget.quiz.questions;
  int get _total => _questions.length;

  void _selectAnswer(int choiceIndex) {
    if (_submitted) return;
    setState(() {
      _answers[_currentIndex] = choiceIndex;
    });
  }

  void _nextQuestion() {
    if (_currentIndex < _total - 1) {
      setState(() => _currentIndex++);
    }
  }

  void _prevQuestion() {
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
    }
  }

  Future<void> _submit() async {
    // Calculate score
    int correct = 0;
    for (int i = 0; i < _total; i++) {
      if (_answers[i] == _questions[i].answerIndex) {
        correct++;
      }
    }

    setState(() {
      _submitting = true;
      _submitError = null;
      _score = correct;
    });

    try {
      await widget.controller.submitQuiz(
        idQuiz: widget.quiz.idQuiz,
        score: correct,
        total: _total,
      );
      if (!mounted) return;
      setState(() {
        _submitted = true;
        _submitting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitted = true;
        _submitting = false;
        _submitError = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.quiz.nomQuiz)),
        body: const Center(child: Text('Ce quiz ne contient aucune question.')),
      );
    }

    if (_submitted) {
      return _buildResultScreen();
    }

    return _buildQuizScreen();
  }

  Widget _buildQuizScreen() {
    final q = _questions[_currentIndex];
    final selectedAnswer = _answers[_currentIndex];
    final allAnswered = _answers.length == _total;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.quiz.nomQuiz, overflow: TextOverflow.ellipsis),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_currentIndex + 1) / _total,
            backgroundColor: const Color(0xFF243049),
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF8B5CF6)),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Question counter
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8B5CF6).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Question ${_currentIndex + 1} / $_total',
                      style: GoogleFonts.syne(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF8B5CF6),
                      ),
                    ),
                  ),
                  const Spacer(),
                  // Answered count
                  Text(
                    '${_answers.length}/$_total répondu${_answers.length > 1 ? 's' : ''}',
                    style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                  ),
                ],
              ),
            ),

            // Question text
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A2235),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF243049)),
                ),
                child: Text(
                  q.question,
                  style: GoogleFonts.syne(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.4,
                  ),
                ),
              ),
            ),

            // Choices
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: q.choices.length,
                itemBuilder: (context, index) {
                  final isSelected = selectedAnswer == index;
                  final letter = String.fromCharCode(65 + index); // A, B, C, D

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _selectAnswer(index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF8B5CF6).withValues(alpha: 0.15)
                                : const Color(0xFF111827),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF8B5CF6)
                                  : const Color(0xFF243049),
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFF8B5CF6)
                                      : const Color(0xFF1A2235),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFF8B5CF6)
                                        : const Color(0xFF334155),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  letter,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  q.choices[index],
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: isSelected ? Colors.white : const Color(0xFFCBD5E1),
                                  ),
                                ),
                              ),
                              if (isSelected)
                                const Icon(Icons.check_circle, color: Color(0xFF8B5CF6), size: 22),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Navigation buttons
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: [
                  if (_currentIndex > 0)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _prevQuestion,
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text('Précédent'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF94A3B8),
                          side: const BorderSide(color: Color(0xFF334155)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  if (_currentIndex > 0) const SizedBox(width: 12),
                  Expanded(
                    child: _currentIndex < _total - 1
                        ? ElevatedButton.icon(
                            onPressed: selectedAnswer != null ? _nextQuestion : null,
                            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                            label: const Text('Suivant'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF8B5CF6),
                              disabledBackgroundColor: const Color(0xFF334155),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          )
                        : ElevatedButton.icon(
                            onPressed: allAnswered && !_submitting ? _submit : null,
                            icon: _submitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.check_circle_outline, size: 18),
                            label: Text(_submitting ? 'Envoi...' : 'Terminer'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              disabledBackgroundColor: const Color(0xFF334155),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultScreen() {
    final percentage = (_score / _total * 100).round();
    final passed = percentage >= 50;

    return Scaffold(
      appBar: AppBar(title: const Text('Résultat')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 20),

              // Score circle
              Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: passed
                        ? [const Color(0xFF10B981), const Color(0xFF34D399)]
                        : [const Color(0xFFEF4444), const Color(0xFFF97316)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (passed ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                          .withValues(alpha: 0.4),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$percentage%',
                      style: GoogleFonts.syne(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '$_score / $_total',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Status text
              Text(
                passed ? 'Bravo ! Quiz réussi !' : 'Dommage, essayez encore !',
                style: GoogleFonts.syne(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: passed ? const Color(0xFF34D399) : const Color(0xFFF97316),
                ),
                textAlign: TextAlign.center,
              ),

              if (_submitError != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Erreur lors de l\'envoi: $_submitError',
                  style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ],

              const SizedBox(height: 30),

              // Question-by-question review
              ...List.generate(_total, (i) {
                final q = _questions[i];
                final userAnswer = _answers[i];
                final isCorrect = userAnswer == q.answerIndex;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A2235),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isCorrect ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isCorrect ? Icons.check_circle : Icons.cancel,
                            color: isCorrect ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Question ${i + 1}',
                              style: GoogleFonts.syne(
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        q.question,
                        style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      if (userAnswer != null && userAnswer < q.choices.length)
                        Text(
                          'Votre réponse: ${q.choices[userAnswer]}',
                          style: TextStyle(
                            color: isCorrect ? const Color(0xFF34D399) : const Color(0xFFFCA5A5),
                            fontSize: 13,
                          ),
                        ),
                      if (!isCorrect && q.answerIndex < q.choices.length)
                        Text(
                          'Bonne réponse: ${q.choices[q.answerIndex]}',
                          style: const TextStyle(color: Color(0xFF34D399), fontSize: 13),
                        ),
                      if (q.explanation != null && q.explanation!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          q.explanation!,
                          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12, fontStyle: FontStyle.italic),
                        ),
                      ],
                    ],
                  ),
                );
              }),

              const SizedBox(height: 20),

              // Return button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Retour aux quiz'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
