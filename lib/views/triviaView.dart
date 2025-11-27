import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mercantil_trivia/datasources/userDataSource.dart';
import 'package:mercantil_trivia/models/quizModel.dart';

import 'package:mercantil_trivia/models/userDataModel.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mongo_dart/mongo_dart.dart' as mongo;

class TriviaAnswerView extends StatefulWidget {
  final Quiz quiz;
  final User currentUser;

  const TriviaAnswerView({
    super.key, 
    required this.quiz, 
    required this.currentUser
  });

  static const name = "trivia-answer";

  @override
  State<TriviaAnswerView> createState() => _TriviaAnswerViewState();
}

class _TriviaAnswerViewState extends State<TriviaAnswerView> {
  int? _selectedAnswerIndex;
  bool _isSubmitted = false;
  bool _isCorrect = false;
  bool _isSaving = false;

  // Colors
  final mercantilBlue = const Color(0xFF0054A6);
  final buttonBlue = const Color(0xFF009CDE);
  final greenColor = const Color(0xFF00C853);
  final redColor = const Color(0xFFD32F2F);
  final lightGreenBg = const Color(0xFFE8F5E9);
  final lightRedBg = const Color(0xFFFFEBEE);

  // --- LOGIC ---

  void _handleOptionTap(int index) {
    if (_isSubmitted) return; // Lock interaction if submitted
    setState(() {
      _selectedAnswerIndex = index;
    });
  }

  Future<void> _handleSubmit() async {
    if (_selectedAnswerIndex == null) return;

    final selectedAnswer = widget.quiz.answers[_selectedAnswerIndex!];
    final bool correct = selectedAnswer.isCorrect;

    setState(() {
      _isSubmitted = true;
      _isCorrect = correct;
    });

    // If correct, save to DB immediately
    if (correct) {
      setState(() => _isSaving = true);
      try {
        // 1. Update MongoDB
        User updatedUser = await MongoDataSource().submitQuizAnswer(
          widget.currentUser, 
          widget.quiz.id, 
          selectedAnswer
        );

        // 2. Update Local Session (SharedPreferences)
        final prefs = await SharedPreferences.getInstance();
        final userMap = {
          'id': updatedUser.id?.toHexString(),
          'name': updatedUser.name,
          'cedula': updatedUser.cedula,
          'score': updatedUser.score,
          'completed_quizzes': updatedUser.completedQuizzes.map((item) {
            return {
              'quiz_id': item.quizId.toHexString(),
              'is_correct': item.isCorrect,
              'timestamp': item.timestamp.toIso8601String(),
            };
          }).toList(),
        };
        await prefs.setString('user_session', jsonEncode(userMap));

      } catch (e) {
        print("❌ Error saving score: $e");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error de conexión guardando el progreso"))
        );
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }

  void _handleRetry() {
    setState(() {
      _isSubmitted = false;
      _isCorrect = false;
      _selectedAnswerIndex = null;
    });
  }

  void _handleContinue() {
    // Pop with 'true' to indicate data changed
    context.pop(true);
  }

  // --- WIDGET BUILD ---

  @override
  Widget build(BuildContext context) {
    // Find max points for badge
    int maxPoints = widget.quiz.answers.fold(0, (max, s) => s.points > max ? s.points : max);

    return Scaffold(
      backgroundColor: mercantilBlue,
      body: SafeArea(
        child: Column(
          children: [
            // --- Top Bar ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back, color: Colors.white70),
                    label: const Text("Volver", style: TextStyle(color: Colors.white70)),
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFFFA726), Color(0xFFFB8C00)]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.emoji_events_outlined, color: Colors.white, size: 18),
                        const SizedBox(width: 5),
                        Text("+$maxPoints pts", 
                           style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  )
                ],
              ),
            ),

            // --- Level Info ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: buttonBlue,
                    radius: 24,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2)
                      ),
                      child: const Center(
                         child: Icon(Icons.radio_button_checked, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Nivel ${widget.quiz.sequenceOrder}: ${widget.quiz.name}", 
                        style: const TextStyle(color: Colors.white, fontSize: 16)),
                      Text("Nivel ${widget.quiz.sequenceOrder} de 7", 
                        style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  )
                ],
              ),
            ),
            
            const SizedBox(height: 25),

            // --- Main Content Card ---
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Color(0xFFF5F7FA), // Light grey/white bg
                  borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20))
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Question
                    Text(
                      widget.quiz.questionText,
                      style: TextStyle(
                        color: mercantilBlue,
                        fontWeight: FontWeight.bold,
                        fontSize: 18
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 30),

                    // Options List
                    Expanded(
                      child: ListView.separated(
                        itemCount: widget.quiz.answers.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 15),
                        itemBuilder: (context, index) {
                          final answer = widget.quiz.answers[index];
                          return _buildOptionCard(index, answer.text, answer.isCorrect);
                        },
                      ),
                    ),

                    // Feedback Banner
                    if (_isSubmitted) ...[
                      const SizedBox(height: 10),
                      _buildFeedbackBanner(),
                    ],

                    const SizedBox(height: 20),

                    // Main Action Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: _buildActionButton(),
                    )
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Helper Widgets ---

  Widget _buildOptionCard(int index, String text, bool isActuallyCorrect) {
    bool isSelected = _selectedAnswerIndex == index;
    
    // Determine styles based on state
    Color borderColor = Colors.grey.shade300;
    Color bgColor = Colors.white;
    IconData? statusIcon;
    Color iconColor = Colors.transparent;

    if (_isSubmitted) {
      if (isSelected && _isCorrect) {
        // Correct selection
        borderColor = greenColor;
        bgColor = lightGreenBg;
        statusIcon = Icons.check_circle_outline;
        iconColor = greenColor;
      } else if (isSelected && !_isCorrect) {
        // Incorrect selection
        borderColor = redColor;
        bgColor = lightRedBg;
        statusIcon = Icons.cancel_outlined;
        iconColor = redColor;
      } else if (!isSelected && isActuallyCorrect && !_isCorrect) {
        // Highlight correct answer if user missed it
        borderColor = greenColor;
        bgColor = Colors.white; // Keep white but green border
        statusIcon = Icons.check_circle_outline;
        iconColor = greenColor;
      }
    } else {
      // Input state
      if (isSelected) {
        borderColor = buttonBlue;
        bgColor = Colors.white;
      }
    }

    return InkWell(
      onTap: () => _handleOptionTap(index),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor, width: isSelected || (_isSubmitted && isActuallyCorrect) ? 2 : 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(text, style: TextStyle(color: Colors.grey[800], fontSize: 16)),
            if (statusIcon != null)
              Icon(statusIcon, color: iconColor)
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackBanner() {
    if (_isCorrect) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: lightGreenBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: greenColor.withOpacity(0.5))
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle, color: greenColor, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "¡Correcto! Has ganado ${widget.quiz.answers[_selectedAnswerIndex!].points} puntos.",
                style: TextStyle(color: Colors.green[900], fontSize: 13),
              ),
            )
          ],
        ),
      );
    } else {
      // Find the text of the correct answer
      String correctAnswerText = widget.quiz.answers.firstWhere((a) => a.isCorrect).text;
      
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: lightRedBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: redColor.withOpacity(0.5))
        ),
        child: Row(
          children: [
            Icon(Icons.cancel, color: redColor, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "Respuesta incorrecta. La respuesta correcta es: $correctAnswerText",
                style: TextStyle(color: Colors.red[900], fontSize: 13),
              ),
            )
          ],
        ),
      );
    }
  }

  Widget _buildActionButton() {
    if (_isSaving) {
      return ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          backgroundColor: greenColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        child: const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
      );
    }

    if (!_isSubmitted) {
      return ElevatedButton(
        onPressed: _selectedAnswerIndex != null ? _handleSubmit : null, // Disable if no selection
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonBlue,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          disabledBackgroundColor: Colors.grey[300],
        ),
        child: const Text("Enviar respuesta", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
      );
    }

    if (_isCorrect) {
      return ElevatedButton(
        onPressed: _handleContinue,
        style: ElevatedButton.styleFrom(
          backgroundColor: greenColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        child: const Text("Continuar", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
      );
    } else {
      return ElevatedButton(
        onPressed: _handleRetry,
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonBlue,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        child: const Text("Volver a intentar", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
      );
    }
  }
}