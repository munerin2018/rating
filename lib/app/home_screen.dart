// =============================================================
// home_screen.dart
// レーティングシステムのメイン画面。
//   ・プレイヤーを追加
//   ・2人と勝敗を選んで「結果を記録」→ Eloでレート更新
//   ・ランキング（レート順）と対戦履歴を表示
// レート計算は elo.dart に分けています。
// ※ データはメモリ上のみ（再読み込みで初期化）。保存は今後の課題。
// =============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'elo.dart';
import 'models.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // 最初に例として3人入れておく
  final List<Player> _players = [
    Player('Aさん'),
    Player('Bさん'),
    Player('Cさん'),
  ];
  final List<String> _history = [];

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _ratingCtrl = TextEditingController(); // 初期レート（任意）
  final TextEditingController _kCtrl =
      TextEditingController(text: '$kFactor'); // 変動幅K（点数の移動分）
  Player? _selA;
  Player? _selB;
  MatchResult _result = MatchResult.aWin;

  @override
  void initState() {
    super.initState();
    _selA = _players.isNotEmpty ? _players[0] : null;
    _selB = _players.length > 1 ? _players[1] : null;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ratingCtrl.dispose();
    _kCtrl.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // プレイヤー追加
  void _addPlayer() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      _showMessage('名前を入力してください');
      return;
    }
    if (_players.any((p) => p.name == name)) {
      _showMessage('同じ名前のプレイヤーがいます');
      return;
    }
    // 初期レート（空なら既定値）。0以上の整数のみ受け付ける。
    final rating = int.tryParse(_ratingCtrl.text.trim()) ?? defaultRating;

    setState(() {
      final p = Player(name, rating: rating < 0 ? 0 : rating);
      _players.add(p);
      _selA ??= p;
      _selB ??= p;
      _nameCtrl.clear();
      _ratingCtrl.clear();
    });
  }

  // プレイヤーの名前・レートを編集する
  Future<void> _editPlayer(Player p) async {
    final nameC = TextEditingController(text: p.name);
    final rateC = TextEditingController(text: '${p.rating}');

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('プレイヤーを編集'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameC,
              decoration: const InputDecoration(labelText: '名前'),
            ),
            TextField(
              controller: rateC,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'レート'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deletePlayer(p);
            },
            child: const Text('削除', style: TextStyle(color: Colors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameC.text.trim();
              final rating = int.tryParse(rateC.text.trim());
              if (name.isEmpty) {
                _showMessage('名前を入力してください');
                return;
              }
              // 自分以外に同名がいないか
              if (_players.any((q) => q != p && q.name == name)) {
                _showMessage('同じ名前のプレイヤーがいます');
                return;
              }
              if (rating == null) {
                _showMessage('レートは数字で入力してください');
                return;
              }
              setState(() {
                p.name = name;
                p.rating = rating;
              });
              Navigator.pop(context);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );

    nameC.dispose();
    rateC.dispose();
  }

  // プレイヤーを削除する
  void _deletePlayer(Player p) {
    setState(() {
      _players.remove(p);
      if (_selA == p) _selA = _players.isNotEmpty ? _players.first : null;
      if (_selB == p) _selB = _players.isNotEmpty ? _players.first : null;
    });
  }

  // 対戦結果を記録（Eloでレート更新）
  void _record() {
    final a = _selA;
    final b = _selB;
    if (a == null || b == null) {
      _showMessage('2人を選んでください');
      return;
    }
    if (identical(a, b)) {
      _showMessage('違うプレイヤーを選んでください');
      return;
    }

    // Aから見た実際のスコア
    final scoreA = _result == MatchResult.aWin
        ? 1.0
        : _result == MatchResult.draw
            ? 0.5
            : 0.0;

    // 変動幅K（点数の移動分）。空や0以下なら既定値。
    final kInput = int.tryParse(_kCtrl.text.trim()) ?? kFactor;
    final k = kInput < 1 ? kFactor : kInput;

    final ea = expectedScore(a.rating, b.rating);
    final newA = updatedRating(a.rating, ea, scoreA, k: k);
    final newB = updatedRating(b.rating, 1 - ea, 1 - scoreA, k: k);
    final beforeA = a.rating;
    final beforeB = b.rating;

    setState(() {
      a.rating = newA;
      b.rating = newB;
      // 成績の更新
      switch (_result) {
        case MatchResult.aWin:
          a.wins++;
          b.losses++;
          break;
        case MatchResult.bWin:
          b.wins++;
          a.losses++;
          break;
        case MatchResult.draw:
          a.draws++;
          b.draws++;
          break;
      }
      // 履歴（新しいものが上）
      final mark = _result == MatchResult.aWin
          ? '○-●'
          : _result == MatchResult.bWin
              ? '●-○'
              : '△-△';
      _history.insert(
        0,
        '${a.name} $mark ${b.name}'
        '（${a.name}: $beforeA→$newA / ${b.name}: $beforeB→$newB）',
      );
    });
  }

  // ランキング（レートの高い順）
  List<Player> get _ranking {
    final list = [..._players];
    list.sort((x, y) => y.rating.compareTo(x.rating));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('レーティングシステム'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          _buildAddPlayer(),
          const Divider(height: 1),
          _buildRecord(),
          const Divider(height: 1),
          Expanded(child: _buildRanking()),
          const Divider(height: 1),
          Expanded(child: _buildHistory()),
        ],
      ),
    );
  }

  // プレイヤー追加フォーム
  Widget _buildAddPlayer() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _nameCtrl,
              onSubmitted: (_) => _addPlayer(),
              decoration: const InputDecoration(
                labelText: 'プレイヤー名',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 84,
            child: TextField(
              controller: _ratingCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'レート',
                hintText: '1500',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: _addPlayer,
            icon: const Icon(Icons.person_add),
            label: const Text('追加'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // 対戦結果の入力
  Widget _buildRecord() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('対戦結果を記録',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _playerDropdown(_selA, (p) => setState(() => _selA = p))),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text('vs'),
              ),
              Expanded(child: _playerDropdown(_selB, (p) => setState(() => _selB = p))),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SegmentedButton<MatchResult>(
                  segments: const [
                    ButtonSegment(value: MatchResult.aWin, label: Text('左の勝ち')),
                    ButtonSegment(value: MatchResult.draw, label: Text('引き分け')),
                    ButtonSegment(value: MatchResult.bWin, label: Text('右の勝ち')),
                  ],
                  selected: {_result},
                  onSelectionChanged: (s) => setState(() => _result = s.first),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('変動幅 (K)　'),
              SizedBox(
                width: 80,
                child: TextField(
                  controller: _kCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    hintText: '$kFactor',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  '※ 1試合で動く最大点（大きいほど変動大）',
                  style: TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Center(
            child: ElevatedButton.icon(
              onPressed: _record,
              icon: const Icon(Icons.check),
              label: const Text('結果を記録'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _playerDropdown(Player? value, ValueChanged<Player?> onChanged) {
    return DropdownButton<Player>(
      value: value,
      isExpanded: true,
      hint: const Text('選択'),
      onChanged: onChanged,
      items: [
        for (final p in _players)
          DropdownMenuItem(value: p, child: Text(p.name)),
      ],
    );
  }

  // ランキング
  Widget _buildRanking() {
    final ranking = _ranking;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text('ランキング', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: ranking.length,
            itemBuilder: (context, i) {
              final p = ranking[i];
              return ListTile(
                dense: true,
                leading: CircleAvatar(child: Text('${i + 1}')),
                title: Text(p.name),
                subtitle: Text('${p.wins}勝 ${p.losses}敗 ${p.draws}分'),
                onTap: () => _editPlayer(p), // 行タップでも編集
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${p.rating}',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    IconButton(
                      tooltip: '編集',
                      icon: const Icon(Icons.edit, size: 18),
                      onPressed: () => _editPlayer(p),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // 対戦履歴
  Widget _buildHistory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text('対戦履歴', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        Expanded(
          child: _history.isEmpty
              ? const Center(
                  child: Text('まだ対戦がありません',
                      style: TextStyle(color: Colors.black45)))
              : ListView.builder(
                  itemCount: _history.length,
                  itemBuilder: (context, i) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.sports_kabaddi, size: 18),
                    title: Text(_history[i], style: const TextStyle(fontSize: 13)),
                  ),
                ),
        ),
      ],
    );
  }
}
