


import 'package:go_router/go_router.dart';
import 'package:mercantil_trivia/views/loginView.dart';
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
      name: TrivaMenuView.name,
      builder: (context, state) => const TrivaMenuView()
      )

  ]
);