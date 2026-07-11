// =============================================================
// elo.dart
// Eloレートの計算だけを集めた純粋ロジック。
// 画面やデータには触れないので、自動テストもしやすくなっています。
//
// Eloの考え方：
//   ・各プレイヤーは「強さの数値（レート）」を持つ
//   ・対戦前に「勝つ確率（期待値）」を計算する
//   ・実際の結果（勝ち=1, 引き分け=0.5, 負け=0）と期待値の差ぶん、
//     レートを増減する（強い人に勝つほど大きく上がる）
// =============================================================

import 'dart:math';

// このシステムの基本値
const int kFactor = 32; // 1試合で動く最大幅
const int defaultRating = 1500; // 初期レート

// プレイヤー(rating)が相手(opponent)に勝つ期待値（0.0〜1.0）
double expectedScore(int rating, int opponent) {
  return 1 / (1 + pow(10, (opponent - rating) / 400));
}

// 試合後の新しいレートを返す。
//   rating   … 現在のレート
//   expected … 勝つ期待値（expectedScore で求めた値）
//   actual   … 実際の結果（1=勝ち / 0.5=引き分け / 0=負け）
int updatedRating(int rating, double expected, double actual, {int k = kFactor}) {
  return (rating + k * (actual - expected)).round();
}
