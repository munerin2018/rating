// Eloレート計算（elo.dart）の自動テストです。

import 'package:flutter_test/flutter_test.dart';

import 'package:rating/app/elo.dart';

void main() {
  group('期待値', () {
    test('同レートなら期待値は0.5', () {
      expect(expectedScore(1500, 1500), closeTo(0.5, 1e-9));
    });
    test('レートが高いほうが期待値も高い', () {
      expect(expectedScore(1700, 1500) > 0.5, isTrue);
      expect(expectedScore(1300, 1500) < 0.5, isTrue);
    });
  });

  group('レート更新', () {
    test('同レートで勝つと +16（K=32の半分）', () {
      final e = expectedScore(1500, 1500); // 0.5
      expect(updatedRating(1500, e, 1.0), 1516);
    });
    test('同レートで負けると -16', () {
      final e = expectedScore(1500, 1500);
      expect(updatedRating(1500, e, 0.0), 1484);
    });
    test('同レートの引き分けは変化なし', () {
      final e = expectedScore(1500, 1500);
      expect(updatedRating(1500, e, 0.5), 1500);
    });
    test('勝者の増加と敗者の減少は対称（合計は保存）', () {
      final ea = expectedScore(1600, 1400);
      final eb = 1 - ea;
      final winnerGain = updatedRating(1600, ea, 1.0) - 1600;
      final loserLoss = 1400 - updatedRating(1400, eb, 0.0);
      expect(winnerGain, loserLoss);
    });
  });
}
