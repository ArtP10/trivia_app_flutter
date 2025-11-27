import 'package:mongo_dart/mongo_dart.dart';

class Quiz {
  final ObjectId id;
  final String name;
  final String description;
  final String difficulty;
  final int sequenceOrder;
  
  // Flattened question structure
  final String questionText;
  final List<QuizAnswer> answers;

  Quiz({
    required this.id,
    required this.name,
    required this.description,
    required this.difficulty,
    required this.sequenceOrder,
    required this.questionText,
    required this.answers,
  });

  factory Quiz.fromMap(Map<String, dynamic> map) {
    return Quiz(
      id: map['_id'] as ObjectId,
      name: map['name'] as String,
      description: map['description'] as String,
      difficulty: map['difficulty'] as String,
      sequenceOrder: map['sequence_order'] as int,
      questionText: map['question_text'] as String,
      answers: (map['answers'] as List)
          .map((item) => QuizAnswer.fromMap(item))
          .toList(),
    );
  }
}

class QuizAnswer {
  final String text;
  final bool isCorrect;
  final int points;

  QuizAnswer({
    required this.text,
    required this.isCorrect,
    required this.points,
  });

  factory QuizAnswer.fromMap(Map<String, dynamic> map) {
    return QuizAnswer(
      text: map['text'] as String,
      isCorrect: map['is_correct'] as bool,
      points: map['points'] as int,
    );
  }
}