import 'package:flutter/material.dart';

class ResultScreen extends StatelessWidget {
  final List<String> players;
  final List<Map<String, int>> playerScores;
  final int Function(int) getTotalScore;

  const ResultScreen({
    super.key,
    required this.players,
    required this.playerScores,
    required this.getTotalScore,
  });

  @override
  Widget build(BuildContext context) {
    // 1. 순위 계산을 위한 데이터 만들기
    List<Map<String, dynamic>> results = [];
    for (int i = 0; i < players.length; i++) {
      results.add({'name': players[i], 'score': getTotalScore(i)});
    }

    // 2. 점수 높은 순으로 정렬 (내림차순)
    results.sort((a, b) => b['score'].compareTo(a['score']));

    return Scaffold(
      backgroundColor: const Color(0xFF151B29),
      appBar: AppBar(
        title: const Text('최종 순위'),
        backgroundColor: const Color(0xFF151B29),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Expanded(
              child: ListView.builder(
                itemCount: results.length,
                itemBuilder: (context, index) {
                  var data = results[index];
                  bool isTop = index == 0; // 1등 여부

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      color: isTop
                          ? const Color(0xFF2A364F)
                          : const Color(0xFF222B3D),
                      borderRadius: BorderRadius.circular(12),
                      border: isTop
                          ? Border.all(color: const Color(0xFFF7C324), width: 2)
                          : null,
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: isTop
                                ? const Color(0xFFF7C324)
                                : Colors.white54,
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Text(
                            data['name'],
                            style: const TextStyle(
                              fontSize: 18,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Text(
                          '${data['score']}점',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isTop
                                ? const Color(0xFFF7C324)
                                : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF7C324),
                ),
                child: const Text(
                  '메인으로 돌아가기',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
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
