// =============================================================
// models.dart
// レーティングシステムで使うデータの形をまとめます。
// レート計算は elo.dart、画面は home_screen.dart に分けています。
// =============================================================

import 'elo.dart';

// プレイヤー（名前・レート・成績）
class Player {
  String name;
  int rating;
  int wins;
  int losses;
  int draws;

  Player(this.name, {this.rating = defaultRating})
      : wins = 0,
        losses = 0,
        draws = 0;

  int get games => wins + losses + draws;
}

// 対戦結果（Aから見た結果）
enum MatchResult { aWin, draw, bWin }
