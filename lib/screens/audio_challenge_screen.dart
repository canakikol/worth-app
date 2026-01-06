import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../data/db_helper.dart';
import '../theme/app_colors.dart';

class AudioChallengeScreen extends StatefulWidget {
  const AudioChallengeScreen({super.key});

  @override
  State<AudioChallengeScreen> createState() => _AudioChallengeScreenState();
}

class _AudioChallengeScreenState extends State<AudioChallengeScreen>
    with SingleTickerProviderStateMixin {
  // ================= TEST STATE =================
  List<Map<String, dynamic>> _questionPool = [];

  int _questionIndex = 0;
  int _totalQuestions = 0;
  int _correctCount = 0;
  int _trophy = 0;

  bool _loading = true;
  bool _showResultScreen = false;
  bool _perfect = false;

  String? _spokenWord; // EN
  List<String> _options = []; // TR

  int? _selectedIndex;
  int? _correctIndex;

  bool _isSpeaking = false;
  final FlutterTts _tts = FlutterTts();

  // ================= ANIMATION =================
  late AnimationController _resultController;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();

    _resultController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _scaleAnim =
        CurvedAnimation(parent: _resultController, curve: Curves.elasticOut);
    _fadeAnim =
        CurvedAnimation(parent: _resultController, curve: Curves.easeIn);

    _initTts();
    _initTest();
  }

  @override
  void dispose() {
    _tts.stop();
    _resultController.dispose();
    super.dispose();
  }

  // ================= TTS =================
  Future<void> _initTts() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);

    _tts.setStartHandler(() {
      if (!mounted) return;
      setState(() => _isSpeaking = true);
    });

    _tts.setCompletionHandler(() {
      if (!mounted) return;
      setState(() => _isSpeaking = false);
    });
  }

  // ================= INIT TEST =================
  Future<void> _initTest() async {
    setState(() {
      _loading = true;
      _showResultScreen = false;
      _questionPool = [];
      _questionIndex = 0;
      _totalQuestions = 0;
      _correctCount = 0;
      _selectedIndex = null;
      _correctIndex = null;
      _spokenWord = null;
      _options = [];
      _perfect = false;
    });

    _trophy = await DBHelper.getTrophyCount();

    final raw = List<Map<String, dynamic>>.from(
      await DBHelper.getAllWords(),
    );

    final filtered = raw
        .where((e) =>
    (e['word'] ?? '').toString().isNotEmpty &&
        (e['meaning_tr'] ?? '').toString().isNotEmpty)
        .toList();

    if (filtered.isEmpty) {
      setState(() {
        _loading = false;
        _spokenWord = null;
      });
      return;
    }

    filtered.shuffle();
    _totalQuestions = min(10, filtered.length);
    _questionPool = filtered.take(_totalQuestions).toList();

    await _loadQuestion();
  }

  // ================= LOAD QUESTION =================
  Future<void> _loadQuestion() async {
    if (_questionIndex >= _totalQuestions) {
      final perfectNow = _correctCount == _totalQuestions;

      if (perfectNow) {
        await DBHelper.incrementTrophy();
        _trophy = await DBHelper.getTrophyCount();
      }

      setState(() {
        _perfect = perfectNow;
        _showResultScreen = true;
      });

      _resultController.forward(from: 0);
      return;
    }

    setState(() {
      _loading = true;
      _selectedIndex = null;
      _correctIndex = null;
    });

    final map = _questionPool[_questionIndex];
    final correctWord = map['word'].toString();
    final correctMeaning = map['meaning_tr'].toString();

    final meanings = _questionPool
        .map((e) => e['meaning_tr'].toString())
        .where((m) => m.isNotEmpty)
        .toSet()
        .toList();

    if (meanings.length < 4) {
      setState(() {
        _spokenWord = null;
        _loading = false;
      });
      return;
    }

    meanings.shuffle();

    final wrongOptions = meanings.where((m) => m != correctMeaning).toList();
    final options = [
      correctMeaning,
      ...wrongOptions.take(3),
    ]..shuffle();

    setState(() {
      _spokenWord = correctWord;
      _options = options;
      _correctIndex = options.indexOf(correctMeaning);
      _loading = false;
    });

    await Future.delayed(const Duration(milliseconds: 200));
    _speak();
  }

  // ================= ACTIONS =================
  Future<void> _speak() async {
    if (_spokenWord == null || _isSpeaking) return;
    await _tts.stop();
    await _tts.speak(_spokenWord!);
  }

  void _onSelect(int index) async {
    if (_selectedIndex != null) return;

    setState(() {
      _selectedIndex = index;
      if (index == _correctIndex) _correctCount++;
    });

    await Future.delayed(const Duration(milliseconds: 1100));

    setState(() {
      _questionIndex++;
    });

    await _loadQuestion();
  }

  void _goHome() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    if (_showResultScreen) {
      return _buildResultScreen();
    }

    final progress = _totalQuestions == 0
        ? 0.0
        : (_questionIndex + 1) / _totalQuestions;

    return Scaffold(
      backgroundColor: AppColors.gradientTop,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          _buildHeader(progress),

          const SizedBox(height: 22),

          GestureDetector(
            onTap: _speak,
            child: AnimatedScale(
              scale: _isSpeaking ? 1.06 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: CircleAvatar(
                radius: 56,
                backgroundColor: AppColors.primary,
                child: const Icon(
                  Icons.volume_up_rounded,
                  size: 46,
                  color: Colors.white,
                ),
              ),
            ),
          ),

          const SizedBox(height: 22),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              children: List.generate(
                _options.length,
                    (index) => _OptionButton(
                  text: _options[index],
                  isCorrect: index == _correctIndex,
                  isSelected: _selectedIndex == index,
                  showResult: _selectedIndex != null,
                  onTap: () => _onSelect(index),
                ),
              ),
            ),
          ),

          if (_selectedIndex != null) _buildFeedbackCard(),
        ],
      ),
    );
  }

  Widget _buildHeader(double progress) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary,
            AppColors.primary.withOpacity(0.85),
          ],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: _goHome,
              ),
              const Spacer(),
              const Text(
                'Ses Yarışması',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              _TrophyChip(count: _trophy),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white.withOpacity(0.3),
              valueColor:
              const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackCard() {
    final correct = _selectedIndex == _correctIndex;

    return Container(
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: correct
            ? Colors.green.withOpacity(0.10)
            : Colors.red.withOpacity(0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(
            correct ? Icons.check : Icons.close,
            color: correct ? Colors.green : Colors.red,
            size: 28,
          ),
          const SizedBox(height: 4),
          Text(
            correct ? 'Doğru!' : 'Yanlış!',
            style: TextStyle(
              color: correct ? Colors.green : Colors.red,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          if (!correct)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Doğru cevap: ${_options[_correctIndex!]}',
                style: const TextStyle(fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }

  // ================= RESULT SCREEN =================
  Widget _buildResultScreen() {
    return Scaffold(
      backgroundColor: AppColors.gradientTop,
      body: Column(
        children: [
          const SizedBox(height: 40),
          FadeTransition(
            opacity: _fadeAnim,
            child: ScaleTransition(
              scale: _scaleAnim,
              child: Container(
                margin: const EdgeInsets.all(24),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    Icon(
                      _perfect ? Icons.emoji_events : Icons.check_circle,
                      size: 88,
                      color: _perfect ? Colors.amber : Colors.green,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _perfect ? 'Mükemmel!' : 'Test Tamamlandı',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$_correctCount / $_totalQuestions doğru',
                      style: const TextStyle(fontSize: 16),
                    ),
                    if (_perfect)
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Text(
                          'Kupa +1 🎉',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () {
                      _resultController.reset();
                      _initTest();
                    },
                    child: const Text(
                      '🔁 Tekrar Oyna',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: _goHome,
                    child: const Text(
                      '🏠 Ana Menüye Dön',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ================= OPTION BUTTON =================
class _OptionButton extends StatelessWidget {
  final String text;
  final bool isCorrect;
  final bool isSelected;
  final bool showResult;
  final VoidCallback onTap;

  const _OptionButton({
    required this.text,
    required this.isCorrect,
    required this.isSelected,
    required this.showResult,
    required this.onTap,
  });

  Color _getColor() {
    if (!showResult) return AppColors.card;
    if (isCorrect) return Colors.green.withOpacity(0.25);
    if (isSelected && !isCorrect) return Colors.red.withOpacity(0.25);
    return AppColors.card;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: showResult ? null : onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 18),
        decoration: BoxDecoration(
          color: _getColor(),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

// ================= TROPHY CHIP =================
class _TrophyChip extends StatelessWidget {
  final int count;

  const _TrophyChip({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events, color: Colors.white, size: 16),
          const SizedBox(width: 4),
          Text('$count', style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }
}
