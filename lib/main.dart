import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
 
void main() {
  runApp(const EchoTapApp());
}

class EchoTapApp extends StatelessWidget {
  const EchoTapApp({super.key});
 
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EchoTap',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F0F1A),
        useMaterial3: true,
      ),
      home: const GameScreen(),
    );
  }
}
 