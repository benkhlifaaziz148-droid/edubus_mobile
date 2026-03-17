import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'mqtt_service.dart';
import 'src/eleve/eleve_dashboard.dart';
import 'src/eleve/eleve_session_controller.dart';

part 'src/main/theme.dart';
part 'src/main/login.dart';
part 'src/main/parent_session.dart';
part 'src/main/chat_bus.dart';
part 'src/main/parent_chat.dart';
part 'src/main/chat_models.dart';
part 'src/main/parent_quiz_results.dart';
part 'src/main/roles.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

final _ChatBus _chatBus = _ChatBus();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'edubus',
      theme: _buildTheme(),     
      home: const LoginScreen(),
    );
  }
}
