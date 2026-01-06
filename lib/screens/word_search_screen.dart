import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../data/db_helper.dart';
import '../theme/app_colors.dart';
import '../models/word.dart';
import '../data/flashcard_store.dart';
import '../services/word_service.dart';

enum SearchState { idle, loading, result }

class WordSearchScreen extends StatefulWidget {
  const WordSearchScreen({super.key});

  @override
  State<WordSearchScreen> createState() => _WordSearchScreenState();
}

class _WordSearchScreenState extends State<WordSearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FlutterTts _tts = FlutterTts();

  SearchState _state = SearchState.idle;
  Word? _word;

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('en-US');
    _tts.setSpeechRate(0.4);
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gradientTop,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              Text(
                'Yeni Kelimeler Bul ve Öğren',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                decoration: InputDecoration(
                  hintText: 'İngilizce kelime yazın...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: AppColors.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: _onSearch,
              ),
              const SizedBox(height: 32),
              _buildContent(),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onSearch(String value) async {
    if (value.trim().isEmpty) return;

    setState(() {
      _state = SearchState.loading;
    });

    try {
      final result = await WordService.fetchWord(value.trim());

      if (!mounted) return;

      setState(() {
        _word = result;
        _state = SearchState.result;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _state = SearchState.idle;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata oluştu: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildContent() {
    switch (_state) {
      case SearchState.loading:
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(40),
            child: CircularProgressIndicator(),
          ),
        );

      case SearchState.result:
        return _ResultCard(
          word: _word!,
          onSpeak: () => _tts.speak(_word!.word),
          onSimilarTap: (w) {
            _controller.text = w;
            _onSearch(w);
          },
        );

      case SearchState.idle:
      default:
        return const _EmptyState();
    }
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 40),
          CircleAvatar(
            radius: 48,
            backgroundColor: AppColors.primary.withOpacity(0.1),
            child: const Icon(
              Icons.search,
              size: 40,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Kelime arayarak başlayın',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          const Text(
            'Anlamını keşfetmek için İngilizce kelime yazın',
            style: TextStyle(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final Word word;
  final VoidCallback onSpeak;
  final void Function(String) onSimilarTap;

  const _ResultCard({
    required this.word,
    required this.onSpeak,
    required this.onSimilarTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 20,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: onSpeak,
                    child: CircleAvatar(
                      backgroundColor:
                      AppColors.primary.withOpacity(0.1),
                      child: const Icon(
                        Icons.volume_up,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    word.pronunciation,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Anlam',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                word.meaningTr,
                style: textTheme.bodyLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                word.meaningEn,
                style: textTheme.bodySmall
                    ?.copyWith(color: Colors.grey),
              ),
              const SizedBox(height: 16),
              const Text(
                'Örnek Cümleler',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Column(
                children: word.examples
                    .map((e) => _ExampleSentence(text: e))
                    .toList(),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                  onPressed: () async {
                    try {
                      try {
                        await DBHelper.insertWord({
                          'word': word.word,
                          'meaning_tr': word.meaningTr,
                          'meaning_en': word.meaningEn,
                        });

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Kelimelere eklendi'),
                          ),
                        );
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Bu kelime zaten var'),
                          ),
                        );
                      }

                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Bu kelime zaten ekli'),
                        ),
                      );
                    }
                  },
                  child: const Text(
                    '+ Flash Kartlara Ekle',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Benzer Kelimeler',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: word.similarWords
              .map(
                (w) => GestureDetector(
              onTap: () => onSimilarTap(w),
              child: _Chip(text: w),
            ),
          )
              .toList(),
        ),
      ],
    );
  }
}

class _ExampleSentence extends StatelessWidget {
  final String text;

  const _ExampleSentence({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;

  const _Chip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(text),
      backgroundColor: AppColors.card,
      shape: StadiumBorder(
        side: BorderSide(
          color: AppColors.primary.withOpacity(0.3),
        ),
      ),
    );
  }
}
