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

enum GameState { idle, showingSequence, awaitingInput, gameOver }
 
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});
 
  @override
  State<GameScreen> createState() => _GameScreenState();
}


class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  static const List<Color> padColors = [
    Color(0xFFFF5470), // red-pink
    Color(0xFF00E5A0), // green
    Color(0xFF3DA9FC), // blue
    Color(0xFFFFD23F), // yellow
  ];

  final List<int> _sequence = [];
  final List<int> _playerInput = [];
  final Random _random = Random();
 
  GameState _state = GameState.idle;
  int? _activePad; // pad currently lit during playback
  int? _tappedPad; // pad currently pressed by player (for feedback)
  int _score = 0;
  int _highScore = 0;

  
  @override
  void initState() {
    super.initState();
    _loadHighScore();
  }
 
  Future<void> _loadHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _highScore = prefs.getInt('echotap_high_score') ?? 0;
    });
  }

  Future<void> _saveHighScoreIfNeeded() async {
    if (_score > _highScore) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('echotap_high_score', _score);
      setState(() => _highScore = _score);
    }
  }
 
  void _startGame() {
    setState(() {
      _sequence.clear();
      _playerInput.clear();
      _score = 0;
      _state = GameState.idle;
    });
    _addStepAndPlay();
  }
 
 
 