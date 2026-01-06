import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../data/db_helper.dart';
import '../data/db_events.dart';
import '../models/word.dart';
import '../theme/app_colors.dart';

class FlashcardsScreen extends StatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  late Future<List<Word>> _wordsFuture;
  final FlutterTts _tts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('en-US');
    _tts.setSpeechRate(0.4);
    _loadWords();

    // 🔥 DB DEĞİŞİKLİĞİNİ DİNLE
    dbChangeNotifier.addListener(_onDbChanged);
  }

  @override
  void dispose() {
    dbChangeNotifier.removeListener(_onDbChanged);
    _tts.stop();
    super.dispose();
  }

  // 🔥 DB değişince tetiklenir
  void _onDbChanged() {
    setState(() {
      _loadWords();
    });
  }

  void _loadWords() {
    _wordsFuture = _fetchWordsFromDb();
  }

  Future<List<Word>> _fetchWordsFromDb() async {
    final data = await DBHelper.getAllWords();
    return data.map((e) {
      return Word(
        word: e['word'],
        pronunciation: '',
        meaningTr: e['meaning_tr'],
        meaningEn: e['meaning_en'] ?? '',
        examples: const [],
        similarWords: const [],
      );
    }).toList();
  }

  // ✅ DELETE
  Future<void> _deleteWord(String word) async {
    await DBHelper.deleteWord(word);
    // notifier zaten tetiklenecek
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gradientTop,
      body: SafeArea(
        child: FutureBuilder<List<Word>>(
          future: _wordsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const _EmptyFlashcards();
            }

            final flashcards = snapshot.data!;

            return ListView.separated(
              padding: const EdgeInsets.all(24),
              itemCount: flashcards.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final word = flashcards[index];
                return _FlashcardItem(
                  word: word,
                  onDelete: () => _deleteWord(word.word),
                  onSpeak: () => _tts.speak(word.word),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// ================= EMPTY STATE =================

class _EmptyFlashcards extends StatelessWidget {
  const _EmptyFlashcards();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bookmark_border,
            size: 64,
            color: AppColors.primary.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          const Text(
            'Henüz kelime eklemedin',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          const Text(
            'Öğrenmek istediğin kelimeleri\nflash kartlara ekle',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ================= FLASHCARD ITEM =================

class _FlashcardItem extends StatelessWidget {
  final Word word;
  final VoidCallback onDelete;
  final VoidCallback onSpeak;

  const _FlashcardItem({
    required this.word,
    required this.onDelete,
    required this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.primary.withOpacity(0.12),
            child: Text(
              word.word[0].toUpperCase(),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  word.word,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  word.meaningTr,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // 🔊 TTS
          IconButton(
            icon: const Icon(Icons.volume_up),
            color: AppColors.primary,
            onPressed: onSpeak,
          ),

          // 🗑️ DELETE
          IconButton(
            icon: const Icon(Icons.delete_outline),
            color: Colors.redAccent,
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Kelime silinsin mi?'),
                  content: Text(
                    '"${word.word}" kelimesi veritabanından silinecek.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('İptal'),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        onDelete();
                      },
                      child: const Text(
                        'Sil',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
