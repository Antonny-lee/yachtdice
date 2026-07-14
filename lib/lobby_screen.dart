import 'package:flutter/material.dart';
import 'dart:core';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'waiting_room_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  TextEditingController nicknameController = TextEditingController();
  TextEditingController roomCodeController = TextEditingController();
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkInviteLink();
  }

  void _checkInviteLink() {
    String? roomFromUrl = Uri.base.queryParameters['room'];
    if (roomFromUrl != null && roomFromUrl.isNotEmpty) {
      setState(() {
        roomCodeController.text = roomFromUrl;
      });
    }
  }

  void _joinOrCreateRoom() async {
    String nickname = nicknameController.text.trim();
    String roomCode = roomCodeController.text.trim();

    // 💡 요청하신 닉네임 빈칸 확인(SnackBar) 로직 완전 삭제!

    // 방 코드를 안 적었다면 무작위 6자리 알파벳/숫자 생성
    if (roomCode.isEmpty) {
      const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
      Random rnd = Random();
      roomCode = String.fromCharCodes(
        Iterable.generate(
          6,
          (_) => chars.codeUnitAt(rnd.nextInt(chars.length)),
        ),
      );
    }

    setState(() {
      isLoading = true;
    });

    try {
      var roomSnapshot = await FirebaseFirestore.instance
          .collection('rooms')
          .doc(roomCode)
          .get();

      bool isHost = !roomSnapshot.exists;

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => WaitingRoomScreen(
            nickname: nickname, // 닉네임이 비어있어도 그대로 넘어갑니다
            roomCode: roomCode,
            isHost: isHost,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('서버 접속 에러: $e')));
    } finally {
      if (mounted)
        setState(() {
          isLoading = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF151B29),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                '요트 다이스',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFF7C324),
                ),
              ),
              const SizedBox(height: 50),

              // 닉네임 입력 칸
              TextField(
                controller: nicknameController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: '닉네임을 입력하세요 (예: 1반_이승원)',
                  hintStyle: const TextStyle(color: Colors.white54),
                  filled: true,
                  fillColor: const Color(0xFF222B3D),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                ),
              ),
              const SizedBox(height: 15),

              // 방 코드 입력 칸
              TextField(
                controller: roomCodeController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: '방 코드를 입력하세요',
                  hintStyle: const TextStyle(color: Colors.white54),
                  filled: true,
                  fillColor: const Color(0xFF222B3D),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // 게임 시작 버튼
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: isLoading ? null : _joinOrCreateRoom,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF7C324),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: isLoading
                      ? const CircularProgressIndicator(color: Colors.black)
                      : const Text(
                          '게임 시작 / 참가하기',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
