class Word {
  final String word;
  final String pronunciation;
  final String meaningTr;
  final String meaningEn;
  final List<String> examples;
  final List<String> similarWords;

  Word({
    required this.word,
    required this.pronunciation,
    required this.meaningTr,
    required this.meaningEn,
    required this.examples,
    required this.similarWords,
  });
}
