import 'dart:math';
import 'package:flutter/material.dart';
import '../data/db_helper.dart';
import '../models/word.dart';
import '../theme/app_colors.dart';

class FlashcardClassicScreen extends StatefulWidget {
  const FlashcardClassicScreen({super.key});

  @override
  State<FlashcardClassicScreen> createState() =>
      _FlashcardClassicScreenState();
}

class _FlashcardClassicScreenState extends State<FlashcardClassicScreen> {
  Word? _currentWord;
  bool _loading = true;

  bool _showFront = true;
  bool _canSwipe = false;

  List<Word> _wordQueue = [];
  int _currentIndex = 0;
  bool _completedOnce = false;

  double _dragX = 0;
  Color _overlayColor = Colors.transparent;

  @override
  void initState() {
    super.initState();
    _loadWords();
  }

  // ================= LOAD =================

  Future<void> _loadWords() async {
    final data = await DBHelper.getAllWords();

    if (!mounted) return;

    if (data.isEmpty) {
      setState(() {
        _currentWord = null;
        _loading = false;
      });
      return;
    }

    _wordQueue = data.map((e) {
      return Word(
        word: e['word'],
        pronunciation: '',
        meaningTr: e['meaning_tr'],
        meaningEn: e['meaning_en'] ?? '',
        examples: const [],
        similarWords: const [],
      );
    }).toList();

    _wordQueue.shuffle();
    _currentIndex = 0;
    _completedOnce = false;

    _setCurrentWord();
  }

  void _setCurrentWord() {
    setState(() {
      _currentWord = _wordQueue[_currentIndex];
      _showFront = true;
      _canSwipe = false;
      _dragX = 0;
      _overlayColor = Colors.transparent;
      _loading = false;
    });
  }

  Future<void> _nextWord() async {
    _currentIndex++;

    if (_currentIndex >= _wordQueue.length) {
      setState(() {
        _completedOnce = true;
        _currentWord = null;
      });
      return;
    }

    _setCurrentWord();
  }

  void _restartGame() {
    setState(() {
      _loading = true;
    });
    _loadWords();
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gradientTop,
      appBar: AppBar(
        title: const Text('Flashcard Classic'),
        backgroundColor: AppColors.gradientTop,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _currentWord == null
          ? _completedOnce
          ? _CompletedAllWords(
        onRestart: _restartGame,
        onExit: () => Navigator.pop(context),
      )
          : const Center(
        child: Text(
          'Önce kelime eklemelisin',
          style: TextStyle(fontSize: 16),
        ),
      )
          : Column(
        children: [
          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'Karta dokun → anlamı gör\nBiliyorsan sağa, bilmiyorsan sola kaydır',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () {
              if (_showFront) {
                setState(() {
                  _showFront = false;
                  _canSwipe = true;
                });
              }
            },
            onPanUpdate: (details) {
              if (!_canSwipe) return;

              setState(() {
                _dragX += details.delta.dx;
                _overlayColor = _dragX > 0
                    ? Colors.green.withOpacity(0.25)
                    : Colors.red.withOpacity(0.25);
              });
            },
            onPanEnd: (_) async {
              if (!_canSwipe) return;

              if (_dragX.abs() > 120) {
                final isRight = _dragX > 0;

                setState(() {
                  _dragX = isRight ? 500 : -500;
                });

                await Future.delayed(
                    const Duration(milliseconds: 180));

                if (isRight) {
                  await DBHelper.markLearned(
                      _currentWord!.word);
                } else {
                  await DBHelper.markForReview(
                      _currentWord!.word);
                }

                await _nextWord();
              } else {
                setState(() {
                  _dragX = 0;
                  _overlayColor = Colors.transparent;
                });
              }
            },
            child: AnimatedContainer(
              duration:
              const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              transform:
              Matrix4.translationValues(_dragX, 0, 0),
              child: Stack(
                children: [
                  _Flashcard(
                    word: _currentWord!,
                    showFront: _showFront,
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: _overlayColor,
                        borderRadius:
                        BorderRadius.circular(28),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 48),
            child: Row(
              mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
              children: const [
                Text(
                  '👈 Bilmiyordum',
                  style: TextStyle(
                      color: Colors.redAccent),
                ),
                Text(
                  'Biliyordum 👉',
                  style: TextStyle(
                      color: AppColors.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ================= COMPLETED =================

class _CompletedAllWords extends StatelessWidget {
  final VoidCallback onRestart;
  final VoidCallback onExit;

  const _CompletedAllWords({
    required this.onRestart,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.celebration,
              size: 64, color: Colors.orange),
          const SizedBox(height: 16),
          const Text(
            'Tüm kelimeleri gördün 🎉',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 220,
            child: ElevatedButton(
              onPressed: onRestart,
              child: const Text('Tekrar Oyna'),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onExit,
            child: const Text('Oyundan Çık'),
          ),
        ],
      ),
    );
  }
}

// ================= CARD =================

class _Flashcard extends StatelessWidget {
  final Word word;
  final bool showFront;

  const _Flashcard({
    required this.word,
    required this.showFront,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      transitionBuilder: (child, animation) {
        final rotate =
        Tween(begin: pi, end: 0.0).animate(animation);

        return AnimatedBuilder(
          animation: rotate,
          child: child,
          builder: (context, child) {
            return Transform(
              transform: Matrix4.rotationY(rotate.value),
              alignment: Alignment.center,
              child: child,
            );
          },
        );
      },
      child: Container(
        key: ValueKey(showFront),
        width: 300,
        height: 220,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: showFront
                ? [
              AppColors.primary.withOpacity(0.9),
              AppColors.primary,
            ]
                : [
              AppColors.card,
              AppColors.card,
            ],
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 24,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: Center(
          child: showFront
              ? Text(
            word.word,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          )
              : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                word.meaningTr,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                word.meaningEn,
                style:
                const TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
