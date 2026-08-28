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

  void _addStepAndPlay() {
    _sequence.add(_random.nextInt(padColors.length));
    _playSequence();
  }
 
  Duration get _stepDuration {
    // Speeds up as the sequence grows, with a floor so it stays playable.
    final ms = max(650 - (_sequence.length * 25), 280);
    return Duration(milliseconds: ms);
  }

  Future<void> _playSequence() async {
    setState(() {
      _state = GameState.showingSequence;
      _playerInput.clear();
    });
 
    // Small pause before playback starts so the player can get ready.
    await Future.delayed(const Duration(milliseconds: 500));
 
    for (final padIndex in _sequence) {
      if (!mounted) return;
      setState(() => _activePad = padIndex);
      await Future.delayed(_stepDuration);
      if (!mounted) return;
      setState(() => _activePad = null);
      await Future.delayed(Duration(milliseconds: (_stepDuration.inMilliseconds * 0.35).round()));
    }
 
    if (!mounted) return;
    setState(() => _state = GameState.awaitingInput);
  }

  void _onPadTapped(int padIndex) {
    if (_state != GameState.awaitingInput) return;
 
    HapticFeedback.lightImpact();
    setState(() => _tappedPad = padIndex);
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _tappedPad = null);
    });
 
    _playerInput.add(padIndex);
    final currentStep = _playerInput.length - 1;
 
    if (_playerInput[currentStep] != _sequence[currentStep]) {
      _endGame();
      return;
    }
 
    if (_playerInput.length == _sequence.length) {
      // Round complete.
      setState(() => _score++);
      HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) _addStepAndPlay();
      });
    }
  }


  void _endGame() {
    HapticFeedback.heavyImpact();
    _saveHighScoreIfNeeded();
    setState(() => _state = GameState.gameOver);
  }
 
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              _buildHeader(),
              const SizedBox(height: 12),
              Expanded(child: _buildCenterArea()),
              const SizedBox(height: 12),
              _buildPadGrid(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

   Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _statChip('SCORE', '$_score'),
        const Text(
          'EchoTap',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: Colors.white,
          ),
        ),
        _statChip('BEST', '$_highScore'),
      ],
    );
  }

  Widget _statChip(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1.5,
            color: Colors.white.withOpacity(0.5),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
 
  Widget _buildCenterArea() {
    switch (_state) {
      case GameState.idle:
        return _buildStartPrompt();
      case GameState.showingSequence:
        return _buildStatusText('Watch closely...', Colors.white70);
      case GameState.awaitingInput:
        return _buildStatusText('Your turn', const Color(0xFF00E5A0));
      case GameState.gameOver:
        return _buildGameOver();
    }
  }
 
  Widget _buildStartPrompt() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Watch the pattern.\nRepeat it back.\nDon\'t break the chain.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 16, height: 1.5),
          ),
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: _startGame,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3DA9FC),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
            child: const Text('START', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
    );
  }
 
  Widget _buildStatusText(String text, Color color) {
    return Center(
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w600),
      ),
    );
  }
 
  Widget _buildGameOver() {
    final bool isNewHighScore = _score >= _highScore && _score > 0;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Chain broken!', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('You reached a score of $_score', style: const TextStyle(color: Colors.white70, fontSize: 15)),
          if (isNewHighScore) ...[
            const SizedBox(height: 6),
            const Text('New best! 🎉', style: TextStyle(color: Color(0xFFFFD23F), fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _startGame,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF5470),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
            child: const Text('TRY AGAIN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
    );
  }
 
  Widget _buildPadGrid() {
    return AspectRatio(
      aspectRatio: 1,
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 4,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        itemBuilder: (context, index) => _buildPad(index),
      ),
    );
  }
 
  Widget _buildPad(int index) {
    final baseColor = padColors[index];
    final bool isLit = _activePad == index || _tappedPad == index;
    final bool isInteractive = _state == GameState.awaitingInput;
 
    return GestureDetector(
      onTap: () => _onPadTapped(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: isLit ? baseColor : baseColor.withOpacity(0.28),
          borderRadius: BorderRadius.circular(24),
          boxShadow: isLit
              ? [
                  BoxShadow(
                    color: baseColor.withOpacity(0.7),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ]
              : [],
          border: Border.all(
            color: baseColor.withOpacity(isInteractive ? 0.9 : 0.4),
            width: 2,
          ),
        ),
      ),
    );
  }
}
 
 
 
 