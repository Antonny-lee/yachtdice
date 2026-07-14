import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'game_screen.dart';

class WaitingRoomScreen extends StatefulWidget {
  final String nickname;
  final String roomCode;
  final bool isHost;

  const WaitingRoomScreen({
    super.key,
    required this.nickname,
    required this.roomCode,
    required this.isHost,
  });

  @override
  State<WaitingRoomScreen> createState() => _WaitingRoomScreenState();
}

class _WaitingRoomScreenState extends State<WaitingRoomScreen> {
  final db = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _joinRoomToDatabase();
  }

  void _joinRoomToDatabase() async {
    if (widget.isHost) {
      await db.collection('rooms').doc(widget.roomCode).set({
        'roomCode': widget.roomCode,
        'players': [widget.nickname],
        'status': 'waiting',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await db.collection('rooms').doc(widget.roomCode).update({
        'players': FieldValue.arrayUnion([widget.nickname]),
      });
    }
  }

  void _startGame() {
    db.collection('rooms').doc(widget.roomCode).update({'status': 'playing'});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF151B29),
      appBar: AppBar(
        leading: TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('← 나가기', style: TextStyle(color: Colors.white70)),
        ),
        leadingWidth: 80,
        backgroundColor: const Color(0xFF151B29),
        elevation: 0,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: db.collection('rooms').doc(widget.roomCode).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFF7C324)),
            );
          }

          var data = snapshot.data!.data() as Map<String, dynamic>;
          List<String> joinedPlayers = List<String>.from(data['players'] ?? []);
          String status = data['status'] ?? 'waiting';

          if (status == 'playing') {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => GameScreen(
                    players: joinedPlayers,
                    localPlayer: widget.nickname,
                    roomCode: widget.roomCode, // 💡 방 코드를 명시적으로 완벽히 전달!
                  ),
                ),
              );
            });
          }

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              children: [
                const SizedBox(height: 10),
                const Text(
                  '대기실',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFF7C324),
                  ),
                ),
                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 20,
                    horizontal: 40,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF222B3D),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        '방 코드',
                        style: TextStyle(color: Colors.white54),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        widget.roomCode,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                ElevatedButton(
                  onPressed: () {
                    String inviteLink =
                        'https://pratice-making-app.web.app/?room=${widget.roomCode}';
                    Clipboard.setData(ClipboardData(text: inviteLink));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('초대 링크가 복사되었습니다! 친구에게 카톡으로 보내주세요.'),
                        backgroundColor: Colors.blueAccent,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                  ),
                  child: const Text(
                    '초대 링크 복사',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF222B3D),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '참가자 (${joinedPlayers.length}/4)',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 15),

                      for (int i = 0; i < joinedPlayers.length; i++) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: i == 0
                                ? Border.all(
                                    color: const Color(0xFFF7C324),
                                    width: 2,
                                  )
                                : Border.all(color: Colors.transparent),
                            borderRadius: BorderRadius.circular(12),
                            color: i == 0
                                ? Colors.transparent
                                : const Color(0xFF151B29),
                          ),
                          child: Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: Colors.blueAccent,
                                child: Icon(Icons.person, color: Colors.white),
                              ),
                              const SizedBox(width: 15),
                              Text(
                                joinedPlayers[i],
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: i == 0
                                      ? const Color(0xFFF7C324)
                                      : Colors.white,
                                ),
                              ),
                              if (joinedPlayers[i] == widget.nickname)
                                const Text(
                                  ' (나)',
                                  style: TextStyle(color: Color(0xFFF7C324)),
                                ),
                              const Spacer(),
                              if (i == 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF7C324),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    '호스트',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),

                const Spacer(),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: (widget.isHost && joinedPlayers.length >= 2)
                        ? _startGame
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF7C324),
                      disabledBackgroundColor: Colors.grey[800],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      !widget.isHost
                          ? '방장의 시작을 기다리는 중...'
                          : (joinedPlayers.length < 2
                                ? '최소 2명이 필요합니다'
                                : '게임 시작'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: (!widget.isHost || joinedPlayers.length < 2)
                            ? Colors.grey
                            : Colors.black,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    );
  }
}
