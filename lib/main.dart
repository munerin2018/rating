// =============================================================
// main.dart
// アプリの入口です。テーマ（色）を決めて、メイン画面を表示します。
// =============================================================

import 'package:flutter/material.dart';

import 'app/home_screen.dart';

void main() {
  runApp(const RatingApp());
}

class RatingApp extends StatelessWidget {
  const RatingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'レーティングシステム',
      debugShowCheckedModeBanner: false, // 右上のDEBUG帯を消す
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: const HomeScreen(),
    );
  }
}
