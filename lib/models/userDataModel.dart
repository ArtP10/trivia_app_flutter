import 'package:mongo_dart/mongo_dart.dart';

// Helper class for the history object
class CompletedQuiz {
  final ObjectId quizId;
  final bool isCorrect;
  final DateTime timestamp;

  CompletedQuiz({
    required this.quizId,
    required this.isCorrect,
    required this.timestamp,
  });

  factory CompletedQuiz.fromMap(Map<String, dynamic> map) {
    return CompletedQuiz(
      quizId: map['quiz_id'] as ObjectId,
      isCorrect: map['is_correct'] as bool,
      // Handle date whether it comes as String (JSON) or Date (Mongo)
      timestamp: map['timestamp'] is DateTime 
          ? map['timestamp'] 
          : DateTime.parse(map['timestamp'].toString()), 
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'quiz_id': quizId,
      'is_correct': isCorrect,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}

class User {
  final ObjectId? id; 
  final String name;
  final String cedula;
  final int score;
  // CHANGED: List of objects, not just ObjectIds
  final List<CompletedQuiz> completedQuizzes; 

  User({
    this.id,
    required this.name,
    required this.cedula,
    this.score = 0,
    this.completedQuizzes = const [],
  });

  // Updated toMap for saving to DB or SharedPreferences
  Map<String, dynamic> toMap() {
    return {
      if (id != null) '_id': id,
      'name': name,
      'cedula': cedula,
      'score': score,
      'completed_quizzes': completedQuizzes.map((e) => e.toMap()).toList(),
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['_id'] as ObjectId?,
      name: map['name'] as String,
      cedula: map['cedula'] as String,
      score: map['score'] as int? ?? 0,
      
      // Updated Parsing Logic
      completedQuizzes: (map['completed_quizzes'] as List?)
              ?.map((e) => CompletedQuiz.fromMap(e))
              .toList() ?? [],
    );
  }

  // Helper to check if a specific quiz is already done
  bool hasCompletedQuiz(ObjectId quizId) {
    return completedQuizzes.any((q) => q.quizId == quizId);
  }
}