import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mercantil_trivia/datasources/userDataSource.dart';
import 'package:mercantil_trivia/models/quizModel.dart';

import 'package:mercantil_trivia/models/userDataModel.dart';
import 'package:mercantil_trivia/views/triviaView.dart';
import 'package:mongo_dart/mongo_dart.dart' as mongo;
import 'package:shared_preferences/shared_preferences.dart';

class TriviaMenuView extends StatefulWidget {
  const TriviaMenuView({super.key});

  static const name = "trivia-menu";

  @override
  State<TriviaMenuView> createState() => _TriviaMenuViewState();
}

class _TriviaMenuViewState extends State<TriviaMenuView> {
  bool _isLoading = true;
  User? _currentUser;
  List<Quiz> _quizzes = [];
  int _totalPossibleScore = 0;
  int _levelsCompleted = 0;
  int _currentSequence = 1;

  // Brand Colors
  final mercantilBlue = const Color(0xFF0054A6);
  final buttonLightBlue = const Color(0xFF009CDE);
  final buttonDarkBlue = const Color(0xFF0054A6);
  final orangeLight = const Color(0xFFFFA726);
  final orangeDark = const Color(0xFFFB8C00);
  final greenColor = const Color(0xFF00C853);
  final lightGreenBg = const Color(0xFFE8F5E9);
  final lockedGrey = const Color(0xFF9E9E9E);
  final lockedBg = const Color(0xFFCFD8DC);

  @override
  void initState() {
    super.initState();
    _loadData();
  }
  

  Future<void> _navigateToQuiz(mongo.ObjectId quizId) async {
    final quiz = _quizzes.firstWhere((q) => q.id == quizId);

    // Using context.push from go_router
    // We pass the widget directly using MaterialPageRoute logic implicitly
    // or we can pass the object via 'extra' if you have set up routes in main.dart.
    
    // However, since you haven't shown me your router setup in main.dart, 
    // YOUR CURRENT APPROACH IS ACTUALLY SAFER. 
    // But if you wanted to use go_router without named routes, it looks like this:
    
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TriviaAnswerView(
          quiz: quiz, 
          currentUser: _currentUser!
        )
      )
    );

    if (result == true) {
      _loadData(); 
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString('user_session');

      if (userJson == null) {
        context.go('/'); // No session, go back to login
        return;
      }

      // --- 1. Rehydrate User Object ---
      Map<String, dynamic> userMap = jsonDecode(userJson);

      // ✅ FIX 1: Convert the String 'id' back to a Mongo 'ObjectId' and map it to '_id'
      if (userMap.containsKey('id')) {
        userMap['_id'] = mongo.ObjectId.parse(userMap['id']);
      }

      // ✅ FIX 2: Convert completed quizzes IDs
      if (userMap['completed_quizzes'] != null) {
        userMap['completed_quizzes'] = (userMap['completed_quizzes'] as List)
            .map((item) {
              item['quiz_id'] = mongo.ObjectId.parse(item['quiz_id']);
              return item;
            }).toList();
      }
      
      _currentUser = User.fromMap(userMap);

      // --- 2. Fetch Quizzes ---
      await MongoDataSource().connect();
      _quizzes = await MongoDataSource().getQuizzes();

      // --- 3. Calculate Stats & Progress ---
      _totalPossibleScore = 0;
      _levelsCompleted = _currentUser!.completedQuizzes.length;
      
      int foundCurrent = -1;

      for (var quiz in _quizzes) {
        int maxQuizPoints = quiz.answers.fold(0, (max, s) => s.points > max ? s.points : max);
        _totalPossibleScore += maxQuizPoints;

        if (foundCurrent == -1 && !_currentUser!.hasCompletedQuiz(quiz.id)) {
           foundCurrent = quiz.sequenceOrder;
        }
      }
      
      if (foundCurrent == -1 && _quizzes.isNotEmpty) {
        _currentSequence = _quizzes.last.sequenceOrder + 1;
      } else {
        _currentSequence = foundCurrent;
      }

    } catch (e) {
      print("❌ Error loading menu data: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error cargando datos: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleLogout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (!mounted) return;
    context.go('/');
  }
/*
  void _navigateToQuiz(mongo.ObjectId quizId) {
    // TODO: Implement navigation to quiz view
    print("Navigate to quiz: ${quizId.toHexString()}");
    // context.push('/quiz/${quizId.toHexString()}');
  }
*/

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(backgroundColor: mercantilBlue, body: const Center(child: CircularProgressIndicator(color: Colors.white)));
    }

    if (_currentUser == null) return const SizedBox.shrink();

    final double progressValue = _totalPossibleScore == 0 ? 0 : _currentUser!.score / _totalPossibleScore;

    // Separate quizzes into lists
    final completedList = _quizzes.where((q) => _currentUser!.hasCompletedQuiz(q.id)).toList();
    final activeList = _quizzes.where((q) => !_currentUser!.hasCompletedQuiz(q.id)).toList();


    return Scaffold(
      backgroundColor: mercantilBlue,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              // --- Header Card ---
              _buildHeaderCard(progressValue),
              
              const SizedBox(height: 25),
              const Text("Mercantil | De la Moneda al Click | Evolución Digital", 
                style: TextStyle(color: Colors.white, fontSize: 12)),
              const SizedBox(height: 25),

              // --- Active & Locked Quizzes ---
              ...activeList.map((quiz) {
                 bool isLocked = quiz.sequenceOrder > _currentSequence;
                 return isLocked ? _buildLockedCard(quiz) : _buildActiveCard(quiz);
              }),

              // --- Section Title for Completed ---
              if (completedList.isNotEmpty) ...[
                 const SizedBox(height: 20),
                 Container(
                   alignment: Alignment.centerLeft,
                   padding: const EdgeInsets.only(left: 10, bottom: 10),
                   child: const Text("Niveles Completados", 
                     style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                 ),
              ],

              // --- Completed Quizzes ---
              ...completedList.map((quiz) => _buildCompletedCard(quiz)),
            ],
          ),
        ),
      ),
    );
  }

  // ================= HELPERS FOR WIDGETS =================

  Widget _buildHeaderCard(double progressValue) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(25.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: User Info & Logout
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.person_outline, color: mercantilBlue),
                      const SizedBox(width: 8),
                      Text(_currentUser!.name, style: TextStyle(color: mercantilBlue, fontWeight: FontWeight.bold, fontSize: 18)),
                    ]),
                    Padding(
                      padding: const EdgeInsets.only(left: 32.0),
                      child: Text(_currentUser!.cedula, style: const TextStyle(color: Colors.grey, fontSize: 14)),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: _handleLogout,
                  icon: const Text("Salir", style: TextStyle(fontWeight: FontWeight.bold)),
                  label: const Icon(Icons.logout, size: 20),
                  style: TextButton.styleFrom(foregroundColor: Colors.grey),
                )
              ],
            ),
            const SizedBox(height: 30),

            // Score Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  Icon(Icons.emoji_events_outlined, color: orangeDark),
                  const SizedBox(width: 8),
                  Text("Puntuación Total", style: TextStyle(color: mercantilBlue, fontWeight: FontWeight.bold, fontSize: 16)),
                ]),
                Text("${_currentUser!.score} pts", style: TextStyle(color: orangeDark, fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
            const SizedBox(height: 15),
            
            // Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progressValue,
                backgroundColor: Colors.orange.shade100,
                color: orangeDark,
                minHeight: 10,
              ),
            ),
            const SizedBox(height: 8),
            Text("$_levelsCompleted de ${_quizzes.length} niveles completados", 
              style: const TextStyle(color: Colors.grey, fontSize: 12)),

            const SizedBox(height: 25),

            // Ranking Button
            Container(
              width: double.infinity,
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [orangeLight, orangeDark]),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [BoxShadow(color: orangeDark.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 4))]
              ),
              child: ElevatedButton.icon(
                onPressed: () { context.push('/ranking', extra: _currentUser); },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent, shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25))
                ),
                icon: const Icon(Icons.trending_up, color: Colors.white),
                label: const Text("Ver Ranking", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Card for Active Level ---
  Widget _buildActiveCard(Quiz quiz) {
    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
             // Number Circle
             CircleAvatar(
               backgroundColor: mercantilBlue,
               radius: 25,
               child: Text("${quiz.sequenceOrder}", style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
             ),
             const SizedBox(width: 15),
             // Text Content
             Expanded(
               child: Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                         Expanded(child: Text("Nivel ${quiz.sequenceOrder}: ${quiz.name}", 
                           style: TextStyle(color: mercantilBlue, fontWeight: FontWeight.bold, fontSize: 16))),
                         _buildPointsChip(quiz),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text("¡Responde correctamente para ganar puntos!", style: TextStyle(color: Colors.grey, fontSize: 13)),
                    const SizedBox(height: 15),
                    ElevatedButton.icon(
                      onPressed: () => _navigateToQuiz(quiz.id),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: buttonLightBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10)
                      ),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text("Comenzar nivel"),
                    )
                 ],
               ),
             )
          ],
        ),
      ),
    );
  }

  // --- Card for Locked Level ---
  Widget _buildLockedCard(Quiz quiz) {
    return Card(
      color: lockedBg.withOpacity(0.8),
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
             CircleAvatar(
               backgroundColor: lockedGrey,
               radius: 25,
               child: const Icon(Icons.lock_outline, color: Colors.white),
             ),
             const SizedBox(width: 15),
             Expanded(
               child: Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                         Expanded(child: Text("Nivel ${quiz.sequenceOrder}: ${quiz.name}", 
                           style: TextStyle(color: mercantilBlue.withOpacity(0.7), fontWeight: FontWeight.bold, fontSize: 16))),
                         _buildPointsChip(quiz, isLocked: true),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text("¡Completa el nivel anterior para desbloquear!", style: TextStyle(color: Colors.grey, fontSize: 13)),
                    const SizedBox(height: 15),
                    ElevatedButton.icon(
                      onPressed: null, // Disabled
                      style: ElevatedButton.styleFrom(
                        backgroundColor: lockedGrey.withOpacity(0.3),
                        disabledForegroundColor: lockedGrey,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10)
                      ),
                      icon: const Icon(Icons.chevron_right),
                      label: const Text("Próximo nivel"),
                    )
                 ],
               ),
             )
          ],
        ),
      ),
    );
  }

  // --- Card for Completed Level ---
  Widget _buildCompletedCard(Quiz quiz) {
    return Card(
      color: lightGreenBg,
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
             CircleAvatar(
               backgroundColor: greenColor,
               radius: 25,
               child: const Icon(Icons.check, color: Colors.white),
             ),
             const SizedBox(width: 15),
             Expanded(
               child: Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                         Expanded(child: Text("Nivel ${quiz.sequenceOrder}: ${quiz.name}", 
                           style: TextStyle(color: mercantilBlue, fontWeight: FontWeight.bold, fontSize: 16))),
                         _buildPointsChip(quiz, isCompleted: true),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text("¡Nivel completado!", style: TextStyle(color: greenColor, fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 15),
                    ElevatedButton(
                      onPressed: null, // Disabled but looks active
                      style: ElevatedButton.styleFrom(
                        backgroundColor: greenColor,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: greenColor,
                        disabledForegroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10)
                      ),
                      child: const Text("Completado"),
                    )
                 ],
               ),
             )
          ],
        ),
      ),
    );
  }

  // --- Helper for the "+100 pts" chip ---
  Widget _buildPointsChip(Quiz quiz, {bool isLocked = false, bool isCompleted = false}) {
    // Find max points for this quiz to display
    int maxPoints = quiz.answers.fold(0, (max, s) => s.points > max ? s.points : max);
    
    Color bgColor = buttonLightBlue.withOpacity(0.1);
    Color textColor = buttonDarkBlue;

    if (isLocked) {
      bgColor = lockedGrey.withOpacity(0.2);
      textColor = lockedGrey;
    } else if (isCompleted) {
       bgColor = greenColor.withOpacity(0.2);
       textColor = greenColor.withOpacity(0.8);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text("+$maxPoints pts", style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }
}