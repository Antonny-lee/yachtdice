import 'package:flutter/material.dart';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'result_screen.dart';

class GameScreen extends StatefulWidget {
  final List<String> players;
  final String localPlayer;
  final String roomCode; // 💡 명시적으로 방 코드 받기

  const GameScreen({
    super.key,
    required this.players,
    required this.localPlayer,
    required this.roomCode,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 💡 내가 굴릴 때 서버에 "나 지금 굴린다!" 라고 알린 뒤 0.4초 후 결과 저장하는 로직
  void rollDice(
    int currentRollsLeft,
    List<int> currentDiceValues,
    List<bool> heldDice,
  ) async {
    if (currentRollsLeft <= 0) return;

    // 1. 서버에 굴리기 시작 상태 알림 (팀원들 화면에도 동시 롤링 표시)
    await _db.collection('rooms').doc(widget.roomCode).update({
      'isRolling': true,
    });

    Future.delayed(const Duration(milliseconds: 400), () async {
      List<int> newDiceValues = List.from(currentDiceValues);
      for (int i = 0; i < 5; i++) {
        if (!heldDice[i]) {
          newDiceValues[i] = Random().nextInt(6) + 1;
        }
      }

      // 2. 결과값을 서버에 저장하고 굴리기 종료 알림
      await _db.collection('rooms').doc(widget.roomCode).update({
        'diceValues': newDiceValues,
        'rollsLeft': currentRollsLeft - 1,
        'isRolling': false,
      });
    });
  }

  void toggleHold(int index, List<bool> heldDice, int rollsLeft) async {
    if (rollsLeft == 3) return;
    List<bool> newHeldDice = List.from(heldDice);
    newHeldDice[index] = !newHeldDice[index];

    await _db.collection('rooms').doc(widget.roomCode).update({
      'heldDice': newHeldDice,
    });
  }

  int calculateScore(String category, List<int> diceValues) {
    int sumOf(int n) =>
        diceValues.where((d) => d == n).fold(0, (a, b) => a + b);
    int sumAll() => diceValues.fold(0, (a, b) => a + b);
    Map<int, int> counts = {};
    for (var d in diceValues) {
      counts[d] = (counts[d] ?? 0) + 1;
    }

    switch (category) {
      case 'Aces (1)':
        return sumOf(1);
      case 'Deuces (2)':
        return sumOf(2);
      case 'Threes (3)':
        return sumOf(3);
      case 'Fours (4)':
        return sumOf(4);
      case 'Fives (5)':
        return sumOf(5);
      case 'Sixes (6)':
        return sumOf(6);
      case 'Choice':
        return sumAll();
      case 'Four of a Kind':
        return counts.values.any((c) => c >= 4) ? sumAll() : 0;
      case 'Full House':
        bool has3 = counts.values.contains(3);
        bool has2 = counts.values.contains(2);
        return ((has3 && has2) || counts.values.contains(5)) ? sumAll() : 0;
      case 'Small Straight':
        var str = (diceValues.toSet().toList()..sort()).join('');
        return (str.contains('1234') ||
                str.contains('2345') ||
                str.contains('3456'))
            ? 15
            : 0;
      case 'Large Straight':
        var str = (diceValues.toSet().toList()..sort()).join('');
        return (str == '12345' || str == '23456') ? 30 : 0;
      case 'Yacht':
        return counts.values.any((c) => c == 5) ? 50 : 0;
      default:
        return 0;
    }
  }

  void recordScore(
    String category,
    int currentPlayerIndex,
    int currentRound,
    List<int> diceValues,
    List<Map<String, int>> playerScores,
  ) async {
    if (playerScores[currentPlayerIndex].containsKey(category)) return;

    List<Map<String, int>> newPlayerScores = List.generate(
      playerScores.length,
      (index) => Map<String, int>.from(playerScores[index]),
    );
    newPlayerScores[currentPlayerIndex][category] = calculateScore(
      category,
      diceValues,
    );

    int nextRound = currentRound;
    if (currentPlayerIndex == widget.players.length - 1) {
      nextRound++;
    }
    int nextPlayerIndex = (currentPlayerIndex + 1) % widget.players.length;

    await _db.collection('rooms').doc(widget.roomCode).update({
      'playerScores': newPlayerScores,
      'currentPlayerIndex': nextPlayerIndex,
      'currentRound': nextRound,
      'rollsLeft': 3,
      'heldDice': [false, false, false, false, false],
      'diceValues': [1, 2, 3, 4, 5],
    });
  }

  void _goToResultScreen(List<Map<String, int>> playerScores) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ResultScreen(
          players: widget.players,
          playerScores: playerScores,
          getTotalScore: (pIndex) => getTotalScore(pIndex, playerScores),
        ),
      ),
    );
  }

  int getSubtotal(int pIndex, List<Map<String, int>> playerScores) {
    var p = playerScores[pIndex];
    return (p['Aces (1)'] ?? 0) +
        (p['Deuces (2)'] ?? 0) +
        (p['Threes (3)'] ?? 0) +
        (p['Fours (4)'] ?? 0) +
        (p['Fives (5)'] ?? 0) +
        (p['Sixes (6)'] ?? 0);
  }

  int getTotalScore(int pIndex, List<Map<String, int>> playerScores) {
    int total = 0;
    playerScores[pIndex].forEach((key, value) => total += value);
    if (getSubtotal(pIndex, playerScores) >= 63) total += 35;
    return total;
  }

  String getCellText(
    int pIndex,
    String category,
    int currentPlayerIndex,
    int rollsLeft,
    List<int> diceValues,
    List<Map<String, int>> playerScores,
    bool isRolling,
  ) {
    if (playerScores[pIndex].containsKey(category)) {
      return playerScores[pIndex][category].toString();
    }
    if (pIndex == currentPlayerIndex && rollsLeft < 3 && !isRolling) {
      return calculateScore(category, diceValues).toString();
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final List<String> categoriesTop = [
      'Aces (1)',
      'Deuces (2)',
      'Threes (3)',
      'Fours (4)',
      'Fives (5)',
      'Sixes (6)',
    ];
    final List<String> categoriesBottom = [
      'Choice',
      'Four of a Kind',
      'Full House',
      'Small Straight',
      'Large Straight',
      'Yacht',
    ];

    return StreamBuilder<DocumentSnapshot>(
      stream: _db.collection('rooms').doc(widget.roomCode).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Scaffold(
            backgroundColor: Color(0xFF151B29),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFFF7C324)),
            ),
          );
        }

        var data = snapshot.data!.data() as Map<String, dynamic>;

        List<int> diceValues = List<int>.from(
          data['diceValues'] ?? [1, 2, 3, 4, 5],
        );
        List<bool> heldDice = List<bool>.from(
          data['heldDice'] ?? [false, false, false, false, false],
        );
        int currentPlayerIndex = data['currentPlayerIndex'] ?? 0;
        int rollsLeft = data['rollsLeft'] ?? 3;
        int currentRound = data['currentRound'] ?? 1;
        bool isRolling = data['isRolling'] ?? false; // 💡 서버에서 실시간으로 롤링 상태 가져오기

        List<dynamic> rawScores = data['playerScores'] ?? [];
        List<Map<String, int>> playerScores = List.generate(
          widget.players.length,
          (index) {
            if (index < rawScores.length) {
              return Map<String, int>.from(rawScores[index] ?? {});
            }
            return {};
          },
        );

        int displayRound = currentRound > 12 ? 12 : currentRound;
        bool isMyTurn =
            widget.players[currentPlayerIndex] == widget.localPlayer;

        if (currentRound > 12) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _goToResultScreen(playerScores),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('요트 다이스'),
            backgroundColor: const Color(0xFF151B29),
            elevation: 0,
            actions: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(right: 20.0),
                  child: Text(
                    'Round $displayRound / 12',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFF7C324),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 5),
                child: Text(
                  isMyTurn
                      ? '나의 턴입니다!'
                      : '${widget.players[currentPlayerIndex]}님의 턴',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isMyTurn ? const Color(0xFFF7C324) : Colors.white70,
                  ),
                ),
              ),

              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: 30,
                  horizontal: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF222B3D),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        5,
                        (index) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6.0),
                          child: DiceWidget(
                            value: diceValues[index],
                            isHeld: heldDice[index],
                            onTap: (isMyTurn && !isRolling)
                                ? () => toggleHold(index, heldDice, rollsLeft)
                                : () {},
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: 240,
                      height: 50,
                      child: ElevatedButton(
                        onPressed:
                            (isRolling ||
                                rollsLeft == 0 ||
                                currentRound > 12 ||
                                !isMyTurn)
                            ? null
                            : () => rollDice(rollsLeft, diceValues, heldDice),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF7C324),
                          foregroundColor: Colors.black,
                          disabledBackgroundColor: Colors.grey[700],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: isRolling
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: Colors.black,
                                ),
                              )
                            : Text(
                                isMyTurn
                                    ? '굴리기 ($rollsLeft회 남음)'
                                    : '상대방 플레이 대기 중...',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF222B3D),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Colors.white12),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Expanded(
                              flex: 3,
                              child: Text(
                                '카테고리',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            for (int i = 0; i < widget.players.length; i++)
                              Expanded(
                                flex: 1,
                                child: Center(
                                  child: Text(
                                    widget.players[i] == widget.localPlayer
                                        ? '나'
                                        : widget.players[i],
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: currentPlayerIndex == i
                                          ? const Color(0xFFF7C324)
                                          : Colors.white70,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          children: [
                            for (var cat in categoriesTop)
                              ScoreRowMultiplayer(
                                category: cat,
                                currentPlayerIndex: currentPlayerIndex,
                                rollsLeft: rollsLeft,
                                getCellText: (pIdx, c) => getCellText(
                                  pIdx,
                                  c,
                                  currentPlayerIndex,
                                  rollsLeft,
                                  diceValues,
                                  playerScores,
                                  isRolling,
                                ),
                                isScoreLocked: (pIndex, category) =>
                                    playerScores[pIndex].containsKey(category),
                                onTap: (isMyTurn && rollsLeft < 3 && !isRolling)
                                    ? () => recordScore(
                                        cat,
                                        currentPlayerIndex,
                                        currentRound,
                                        diceValues,
                                        playerScores,
                                      )
                                    : () {},
                                playerCount: widget.players.length,
                              ),
                            const Divider(
                              color: Colors.white24,
                              thickness: 1,
                              height: 1,
                            ),
                            Container(
                              color: const Color(0xFF1A2234),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  const Expanded(
                                    flex: 3,
                                    child: Text(
                                      '보너스 (63점 이상)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  for (
                                    int i = 0;
                                    i < widget.players.length;
                                    i++
                                  )
                                    Expanded(
                                      flex: 1,
                                      child: Center(
                                        child: Text(
                                          '${getSubtotal(i, playerScores)}/63',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color:
                                                getSubtotal(i, playerScores) >=
                                                    63
                                                ? Colors.greenAccent
                                                : Colors.white54,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const Divider(
                              color: Colors.white24,
                              thickness: 1,
                              height: 1,
                            ),
                            for (var cat in categoriesBottom)
                              ScoreRowMultiplayer(
                                category: cat,
                                currentPlayerIndex: currentPlayerIndex,
                                rollsLeft: rollsLeft,
                                getCellText: (pIdx, c) => getCellText(
                                  pIdx,
                                  c,
                                  currentPlayerIndex,
                                  rollsLeft,
                                  diceValues,
                                  playerScores,
                                  isRolling,
                                ),
                                isScoreLocked: (pIndex, category) =>
                                    playerScores[pIndex].containsKey(category),
                                onTap: (isMyTurn && rollsLeft < 3 && !isRolling)
                                    ? () => recordScore(
                                        cat,
                                        currentPlayerIndex,
                                        currentRound,
                                        diceValues,
                                        playerScores,
                                      )
                                    : () {},
                                playerCount: widget.players.length,
                              ),
                            const Divider(
                              color: Colors.white24,
                              thickness: 1,
                              height: 1,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                              child: Row(
                                children: [
                                  const Expanded(
                                    flex: 3,
                                    child: Text(
                                      '총점 (Total)',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  for (
                                    int i = 0;
                                    i < widget.players.length;
                                    i++
                                  )
                                    Expanded(
                                      flex: 1,
                                      child: Center(
                                        child: Text(
                                          getTotalScore(
                                            i,
                                            playerScores,
                                          ).toString(),
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }
}

class DiceWidget extends StatelessWidget {
  final int value;
  final bool isHeld;
  final VoidCallback onTap;

  const DiceWidget({
    super.key,
    required this.value,
    required this.isHeld,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        height: 80,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: isHeld
              ? Border.all(color: const Color(0xFFF7C324), width: 4)
              : Border.all(color: Colors.transparent, width: 4),
        ),
        child: _buildDiceFaces(),
      ),
    );
  }

  Widget _buildDot() {
    return Container(
      width: 14,
      height: 14,
      decoration: const BoxDecoration(
        color: Color(0xFF151B29),
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _buildDiceFaces() {
    switch (value) {
      case 1:
        return Center(child: _buildDot());
      case 2:
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [_buildDot()],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [_buildDot()],
            ),
          ],
        );
      case 3:
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [_buildDot()],
            ),
            Center(child: _buildDot()),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [_buildDot()],
            ),
          ],
        );
      case 4:
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [_buildDot(), _buildDot()],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [_buildDot(), _buildDot()],
            ),
          ],
        );
      case 5:
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [_buildDot(), _buildDot()],
            ),
            Center(child: _buildDot()),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [_buildDot(), _buildDot()],
            ),
          ],
        );
      case 6:
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [_buildDot(), _buildDot()],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [_buildDot(), _buildDot()],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [_buildDot(), _buildDot()],
            ),
          ],
        );
      default:
        return const SizedBox();
    }
  }
}

class ScoreRowMultiplayer extends StatelessWidget {
  final String category;
  final int currentPlayerIndex;
  final int rollsLeft;
  final String Function(int, String) getCellText;
  final bool Function(int, String) isScoreLocked;
  final VoidCallback onTap;
  final int playerCount;

  const ScoreRowMultiplayer({
    super.key,
    required this.category,
    required this.currentPlayerIndex,
    required this.rollsLeft,
    required this.getCellText,
    required this.isScoreLocked,
    required this.onTap,
    required this.playerCount,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.white12)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(
                category,
                style: const TextStyle(fontSize: 14, color: Colors.white70),
              ),
            ),
            for (int i = 0; i < playerCount; i++)
              Expanded(
                flex: 1,
                child: Center(
                  child: Text(
                    getCellText(i, category),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: getCellText(i, category) != ''
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isScoreLocked(i, category)
                          ? Colors.white
                          : (i == currentPlayerIndex &&
                                rollsLeft < 3 &&
                                getCellText(i, category) != '')
                          ? const Color(0xFFF7C324)
                          : Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
