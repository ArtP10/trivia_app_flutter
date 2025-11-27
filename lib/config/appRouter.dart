


import 'package:go_router/go_router.dart';
import 'package:mercantil_trivia/models/userDataModel.dart';
import 'package:mercantil_trivia/views/loginView.dart';
import 'package:mercantil_trivia/views/rankingView.dart';
import 'package:mercantil_trivia/views/triviaMenuView.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      name: LoginView.name,
      builder: (context, state) => const LoginView()
    ),
    GoRoute(path: '/trivia-menu',
      name: TriviaMenuView.name,
      builder: (context, state) => const TriviaMenuView()
      ),
      GoRoute(
      path: '/ranking',
      name: TriviaRankingView.name,
      builder: (context, state) {
        // We extract the 'User' object passed via the 'extra' parameter
        final user = state.extra as User; 
        return TriviaRankingView(currentUser: user);
      }
    )

  ]
);