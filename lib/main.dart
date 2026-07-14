import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'lobby_screen.dart'; // 💡 원하시는 첫 화면(위 이미지) 불러오기

void main() async {
  // 기존 파이어베이스 초기화 및 필수 설정 (절대 건드리지 않음)
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '요트 다이스',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.cyan, // 기존 테마 색상 (절대 건드리지 않음)
        scaffoldBackgroundColor: const Color(0xFF151B29), // 기존 배경색 (절대 건드리지 않음)
      ),
      // 💡 오직 여기만 수정됨: 기존 LoginScreen()을 완전히 삭제하고 원하시는 LobbyScreen()을 첫 화면으로 지정!
      home: const LobbyScreen(),
    );
  }
}

// ✂️ (요청하신 class LoginScreen { ... text: '1반_이승원' ... } 및 간편 로그인 코드는 100% 완전 삭제되었습니다!)
