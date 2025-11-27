import 'package:flutter/material.dart';

class TrivaMenuView extends StatelessWidget {
  const TrivaMenuView({super.key});

  static const name = "trivia-menu-view";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body:Container(
        child:Center(child:Text('Trivia'))
      )

    );
  }
}