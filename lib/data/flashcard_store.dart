import '../models/word.dart';

class FlashcardStore {
  static final List<Word> _flashcards = [];

  static List<Word> get all => _flashcards;

  static void add(Word word) {
    if (!contains(word.word)) {
      _flashcards.add(word);
    }
  }

  static void remove(String wordText) {
    _flashcards.removeWhere((w) => w.word == wordText);
  }

  static bool contains(String wordText) {
    return _flashcards.any((w) => w.word == wordText);
  }
}
