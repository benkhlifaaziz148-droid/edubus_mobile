import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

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
part 'src/main/chauffeur_session.dart';
part 'src/main/parent_bus_tracking.dart';
part 'src/main/parent_presence.dart';

void main() async {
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