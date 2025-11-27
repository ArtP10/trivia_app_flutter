import 'package:mercantil_trivia/models/quizModel.dart';
import 'package:mercantil_trivia/models/userDataModel.dart';
import 'package:mongo_dart/mongo_dart.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';


class MongoDataSource {
  // Singleton pattern: ensures we only have one connection open at a time
  static final MongoDataSource _instance = MongoDataSource._internal();
  factory MongoDataSource() => _instance;
  MongoDataSource._internal();

  Db? _db;

  // Getters for your collections
  DbCollection get _users => _db!.collection('users');
  DbCollection get _quizzes => _db!.collection('quizzes');

  /// Initialize connection using variables from .env
  Future<void> connect() async {
    if (_db != null && _db!.isConnected) return;

    try {
      final user = dotenv.env['DB_USER'];
      final pass = dotenv.env['DB_PASS'];
      final host = dotenv.env['DB_HOST']; // e.g., cluster0.xyz.mongodb.net
      final dbName = 'trivia_mercantil';

      // Construct the Connection URI
      // Note: If using Atlas, 'mongodb+srv' is common.
      final uri = 'mongodb+srv://$user:$pass@$host/$dbName?retryWrites=true&w=majority';
      
      _db = await Db.create(uri);
      await _db!.open();
      print("✅ Connected to MongoDB!");
    } catch (e) {
      print("❌ Connection Error: $e");
      rethrow;
    }
  }

  // ==========================================
  // User Operations
  // ==========================================

  /// Register a new user
  Future<void> createUser(String name, String cedula) async {
    // Check if user already exists
    final existing = await getUserByCedula(cedula);
    if (existing != null) {
      throw Exception('User with this cedula already exists');
    }

    final newUser = User(
      name: name, 
      cedula: cedula,
      score: 0,
      completedQuizzes: []
    );

    await _users.insert(newUser.toMap());
  }

  /// Get user details by Cedula
  Future<User?> getUserByCedula(String cedula) async {
    final data = await _users.findOne(where.eq('cedula', cedula));
    if (data == null) return null;
    return User.fromMap(data);
  }

  /// Update user score after a game
  Future<void> addScore(String cedula, int pointsToAdd, ObjectId quizId) async {
    await _users.update(
      where.eq('cedula', cedula),
      modify
        .inc('score', pointsToAdd) // Increment score
        .push('completed_quizzes', quizId) // Add quiz ID to array
    );
  }

  // ==========================================
  // Quiz Operations
  // ==========================================

  /// Get all quizzes
  Future<List<Map<String, dynamic>>> getAllQuizzes() async {
    return await _quizzes.find().toList();
  }

  /// Close connection when app terminates
  void close() {
    _db?.close();
  }

  Future<User?> getUserByCedulaAndName(String cedula, String name) async {
    final data = await _users.findOne(
      where.eq('cedula', cedula).eq('name', name),
    );
    
    if (data == null) return null;
    return User.fromMap(data);
  }


  Future<List<Quiz>> getQuizzes() async {
    final data = await _quizzes.find(
      where.sortBy('sequence_order')
    ).toList();
    
    return data.map((map) => Quiz.fromMap(map)).toList();
  }

  /// Submit an answer for a quiz
  /// 
  /// [user]: The current logged-in user
  /// [quizId]: The ID of the quiz being answered
  /// [selectedAnswer]: The answer object selected by the user
  Future<User> submitQuizAnswer(User user, ObjectId quizId, QuizAnswer selectedAnswer) async {
    
    // 1. Validation: Prevent answering twice locally before hitting DB
    if (user.hasCompletedQuiz(quizId)) {
      throw Exception("User has already completed this quiz.");
    }

    // 2. Prepare the update modifier
    var modifier = modify;

    // A. Always push to history (whether correct or incorrect)
    final historyObject = {
      'quiz_id': quizId,
      'is_correct': selectedAnswer.isCorrect,
      'timestamp': DateTime.now()
    };
    
    modifier = modifier.push('completed_quizzes', historyObject);

    // B. If correct, increment score
    if (selectedAnswer.isCorrect) {
      modifier = modifier.inc('score', selectedAnswer.points);
    }

    // 3. Execute Update
    await _users.update(
      where.eq('_id', user.id), 
      modifier
    );

    // 4. Return updated User object so UI can refresh immediately
    // We re-fetch to ensure we have the exact server state
    final updatedUser = await _users.findOne(where.eq('_id', user.id));
    
    if (updatedUser == null) throw Exception("Error updating user state");
    
    return User.fromMap(updatedUser);
  }


  Future<List<User>> getLeaderboard() async {
    final data = await _users.find(
      where.sortBy('score', descending: true).limit(50)
    ).toList();
    
    return data.map((e) => User.fromMap(e)).toList();
  }
  
}


