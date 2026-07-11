// 画面が表示されることを確認する簡単なテストです。

import 'package:flutter_test/flutter_test.dart';

import 'package:rating/main.dart';

void main() {
  testWidgets('タイトルと初期プレイヤーが表示される', (WidgetTester tester) async {
    await tester.pumpWidget(const RatingApp());
    await tester.pump();

    expect(find.text('レーティングシステム'), findsOneWidget);
    expect(find.text('ランキング'), findsOneWidget);
    // 初期レート1500が複数表示される（ListViewは可視ぶんのみ生成）
    expect(find.text('1500'), findsAtLeastNWidgets(2));
  });
}
