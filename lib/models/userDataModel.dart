import 'package:mongo_dart/mongo_dart.dart';

class User {
  final ObjectId? id; 
  final String name;
  final String cedula;
  final int score;
  final List<ObjectId> completedQuizzes;

  User({
    this.id,
    required this.name,
    required this.cedula,
    this.score = 0,
    this.completedQuizzes = const [],
  });


  Map<String, dynamic> toMap() {
    return {
     
      if (id != null) '_id': id,
      'name': name,
      'cedula': cedula,
      'score': score,
      'completed_quizzes': completedQuizzes,
    };
  }


  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['_id'] as ObjectId?,
      name: map['name'] as String,
      cedula: map['cedula'] as String,
  
      score: map['score'] as int? ?? 0,

      completedQuizzes: (map['completed_quizzes'] as List?)
              ?.map((e) => e as ObjectId)
              .toList() ??
          [],
    );
  }
}