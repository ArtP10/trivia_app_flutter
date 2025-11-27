import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mercantil_trivia/models/userDataModel.dart';
import 'package:mercantil_trivia/datasources/userDataSource.dart';

class TriviaRankingView extends StatefulWidget {
  final User currentUser;

  const TriviaRankingView({super.key, required this.currentUser});

  static const name = "trivia-ranking";

  @override
  State<TriviaRankingView> createState() => _TriviaRankingViewState();
}

class _TriviaRankingViewState extends State<TriviaRankingView> {
  bool _isLoading = true;
  List<User> _users = [];
  
  // Hardcoded total levels for display (based on your image showing "x/7")
  final int _totalLevels = 7; 

  // Colors
  final mercantilBlue = const Color(0xFF0054A6);
  final lightBlueBg = const Color(0xFFE3F2FD); // For the table header/alt rows if needed

  @override
  void initState() {
    super.initState();
    _loadLeaderboard();
  }

  Future<void> _loadLeaderboard() async {
    try {
      final users = await MongoDataSource().getLeaderboard();
      if (mounted) {
        setState(() {
          _users = users;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Error loading leaderboard: $e");
      if(mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: mercantilBlue,
      appBar: AppBar(
        backgroundColor: mercantilBlue,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        title: const Text("Ranking", style: TextStyle(color: Colors.white)),
        centerTitle: true,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.white))
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
            child: Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              elevation: 0, // Flat card as per image
              child: Column(
                children: [
                  // --- Header ---
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F6FC), // Very light blue header
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(20), 
                        topRight: Radius.circular(20)
                      ),
                    ),
                    child: Center(
                      child: Text(
                        "Resultados de la participación",
                        style: TextStyle(
                          color: mercantilBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 18
                        ),
                      ),
                    ),
                  ),

                  // --- Table Headers ---
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
                    child: Row(
                      children: [
                        SizedBox(width: 40, child: _headerText("Posición")),
                        const SizedBox(width: 10),
                        Expanded(child: _headerText("Participante")),
                        SizedBox(width: 60, child: Center(child: _headerText("Niveles"))),
                        SizedBox(width: 60, child: Align(alignment: Alignment.centerRight, child: _headerText("Puntos"))),
                      ],
                    ),
                  ),
                  const Divider(height: 1),

                  // --- List of Users ---
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      itemCount: _users.length,
                      separatorBuilder: (ctx, i) => const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0xFFEEEEEE)),
                      itemBuilder: (context, index) {
                        final user = _users[index];
                        return _buildUserRow(user, index);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Widget _headerText(String text) {
    return Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
    );
  }

  Widget _buildUserRow(User user, int index) {
    final int position = index + 1;
    final bool isCurrentUser = user.cedula == widget.currentUser.cedula;

    // Text Style Logic
    final nameStyle = TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 14,
      color: isCurrentUser ? mercantilBlue : Colors.black87
    );
    
    final subtextStyle = TextStyle(
      fontSize: 12,
      color: isCurrentUser ? mercantilBlue.withOpacity(0.7) : Colors.grey[600]
    );

    return Container(
      color: isCurrentUser ? mercantilBlue.withOpacity(0.05) : Colors.transparent, // Subtle highlight bg
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        children: [
          // 1. Position Icon
          SizedBox(
            width: 40, 
            child: _buildRankIcon(position, isCurrentUser),
          ),
          const SizedBox(width: 10),

          // 2. Participant Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name, style: nameStyle, overflow: TextOverflow.ellipsis),
                Text(user.cedula, style: subtextStyle), // Formatting 12.345.678 could be done here
              ],
            ),
          ),

          // 3. Levels
          SizedBox(
            width: 60,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(10)
                ),
                child: Text(
                  "${user.completedQuizzes.length}/$_totalLevels",
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black54),
                ),
              ),
            ),
          ),

          // 4. Points
          SizedBox(
            width: 60,
            child: Text(
              "${user.score}",
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: isCurrentUser ? mercantilBlue : Colors.black87
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankIcon(int position, bool isCurrentUser) {
    switch (position) {
      case 1:
        return const Icon(Icons.emoji_events, color: Color(0xFFFFD700), size: 24); // Gold
      case 2:
        return const Icon(Icons.emoji_events, color: Color(0xFFC0C0C0), size: 24); // Silver
      case 3:
        return const Icon(Icons.emoji_events, color: Color(0xFFCD7F32), size: 24); // Bronze
      default:
        return Text(
          "#$position",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isCurrentUser ? mercantilBlue : Colors.grey[600]
          ),
        );
    }
  }
}