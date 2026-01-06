import 'dart:math';
import 'package:flutter/material.dart';
import '../data/db_helper.dart';
import '../models/word.dart';
import '../theme/app_colors.dart';

class MultipleChoiceScreen extends StatefulWidget {
  const MultipleChoiceScreen({super.key});

  @override
  State<MultipleChoiceScreen> createState() => _MultipleChoiceScreenState();
}

class _MultipleChoiceScreenState extends State<MultipleChoiceScreen>
    with SingleTickerProviderStateMixin {
  // ================= TEST STATE =================
  List<Map<String, dynamic>> _questionPool = [];
  int _questionIndex = 0;
  int _totalQuestions = 0;
  int _correctCount = 0;

  int _trophy = 0;

  Word? _currentWord;
  List<String> _options = [];

  bool _loading = true;
  bool _showResultScreen = false;

  int? _selectedIndex;
  int? _correctIndex;

  // Result flags
  bool _perfect = false;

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

    _initTest();
  }

  @override
  void dispose() {
    _resultController.dispose();
    super.dispose();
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

      _currentWord = null;
      _options = [];

      _perfect = false;
    });


    final trophyFromDb = await DBHelper.getTrophyCount();
    _trophy = trophyFromDb;

    final data = List<Map<String, dynamic>>.from(
      await DBHelper.getAllWords(),
    );


    final filtered = data
        .where(
          (e) => (e['meaning_tr'] ?? '').toString().trim().isNotEmpty,
    )
        .toList();

    if (filtered.isEmpty) {
      setState(() {
        _loading = false;
        _currentWord = null;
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
        _trophy++;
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
    final correctMeaning = (map['meaning_tr'] ?? '').toString().trim();


    final meanings = _questionPool
        .map((e) => (e['meaning_tr'] ?? '').toString().trim())
        .where((m) => m.isNotEmpty)
        .toSet()
        .toList();


    if (meanings.length < 4) {
      setState(() {
        _currentWord = null;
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
      _currentWord = Word(
        word: map['word'].toString(),
        pronunciation: '',
        meaningTr: correctMeaning,
        meaningEn: '',
        examples: const [],
        similarWords: const [],
      );

      _options = options;
      _correctIndex = options.indexOf(correctMeaning);

      _loading = false;
    });
  }

  // ================= SELECT =================
  void _onSelect(int index) async {
    if (_selectedIndex != null) return;

    final isCorrect = index == _correctIndex;

    setState(() {
      _selectedIndex = index;

      if (isCorrect) {
        _correctCount++; //
      }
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

    final double progress = _totalQuestions == 0
        ? 0.0
        : (_questionIndex + 1) / _totalQuestions;

    return Scaffold(
      backgroundColor: AppColors.gradientTop,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _currentWord == null
          ? const Center(
        child: Text(
          'Multiple Choice için en az 4 kelime eklemelisin',
          style: TextStyle(fontSize: 16),
        ),
      )
          : Column(
        children: [
          // ================= HEADER =================
          Container(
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
                      icon: const Icon(Icons.arrow_back,
                          color: Colors.white),
                      onPressed: _goHome,
                    ),
                    const Spacer(),
                    const Text(
                      'Çoktan Seçmeli',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.emoji_events,
                              color: Colors.white, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '$_trophy',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor:
                    Colors.white.withOpacity(0.3),
                    valueColor: const AlwaysStoppedAnimation(
                      Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Soru ${_questionIndex + 1}/$_totalQuestions',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // ================= QUESTION CARD =================
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  'Bu kelimenin anlamı nedir?',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _currentWord!.word,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // ================= OPTIONS =================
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

          // ================= FEEDBACK (ALTA) =================
          if (_selectedIndex != null)
            Container(
              margin: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _selectedIndex == _correctIndex
                    ? Colors.green.withOpacity(0.10)
                    : Colors.red.withOpacity(0.10),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _selectedIndex == _correctIndex
                      ? Colors.green.withOpacity(0.25)
                      : Colors.red.withOpacity(0.25),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    _selectedIndex == _correctIndex
                        ? Icons.check
                        : Icons.close,
                    color: _selectedIndex == _correctIndex
                        ? Colors.green
                        : Colors.red,
                    size: 28,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _selectedIndex == _correctIndex
                        ? 'Doğru!'
                        : 'Yanlış!',
                    style: TextStyle(
                      color: _selectedIndex == _correctIndex
                          ? Colors.green
                          : Colors.red,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  if (_selectedIndex != _correctIndex)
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
          // Header aynı dil
          Container(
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
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: _goHome,
                ),
                const Spacer(),
                const Text(
                  'Sonuç',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.emoji_events,
                          color: Colors.white, size: 16),
                      const SizedBox(width: 4),
                      Text('$_trophy',
                          style: const TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // Result Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: FadeTransition(
              opacity: _fadeAnim,
              child: ScaleTransition(
                scale: _scaleAnim,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 20,
                        offset: Offset(0, 10),
                      ),
                    ],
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
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                      ),
                      if (_perfect) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.amber.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.amber.withOpacity(0.35),
                            ),
                          ),
                          child: const Text(
                            'Kupa +1 🎉',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Buttons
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
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      side: BorderSide(
                        color: AppColors.primary.withOpacity(0.5),
                      ),
                    ),
                    onPressed: _goHome,
                    child: const Text(
                      '🏠 Ana Menüye Dön',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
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

// ================= OPTION BUTTON (DAHA BÜYÜK) =================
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

    if (isCorrect) {
      return Colors.green.withOpacity(0.25);
    }

    if (isSelected && !isCorrect) {
      return Colors.red.withOpacity(0.25);
    }

    return AppColors.card;
  }

  @override
  Widget build(BuildContext context) {
    final showIcon = showResult && (isCorrect || isSelected);

    IconData? icon;
    Color? iconColor;

    if (showResult && isCorrect) {
      icon = Icons.check;
      iconColor = Colors.green;
    } else if (showResult && isSelected && !isCorrect) {
      icon = Icons.close;
      iconColor = Colors.red;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 18),
        decoration: BoxDecoration(
          color: _getColor(),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: showResult && isCorrect ? Colors.green : Colors.transparent,
            width: 2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 10,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (showIcon && icon != null)
              Icon(icon, color: iconColor, size: 22),
          ],
        ),
      ),
    );
  }
}
