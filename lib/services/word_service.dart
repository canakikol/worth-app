import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/word.dart';

class WordService {
  static const String _apiKey = 'AIzaSyA_6nviJRG4XTXsSCurMfOWgUy35ONuE7s';

  static const String _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

  static Future<Word> fetchWord(String query) async {
    final response = await http.post(
      Uri.parse('$_endpoint?key=$_apiKey'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "contents": [
          {
            "role": "user",
            "parts": [
              {
                "text": """
You are a bilingual dictionary API.

Return ONLY valid raw JSON.
Do NOT use markdown.
Do NOT add explanations.

JSON format:
{
  "word": "$query",
  "pronunciation": "...",
  "meaning_tr": "...",
  "meaning_en": "...",
  "examples": ["...", "..."],
  "similarWords": ["...", "...", "..."]
}

Rules:
- meaning_tr must be very short (1-2 Turkish words)
"""
              }
            ]
          }
        ]
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}: ${response.body}');
    }

    final data = jsonDecode(response.body);

    final rawText =
    data['candidates'][0]['content']['parts'][0]['text'];

    final cleaned = rawText
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();

    final parsed = jsonDecode(cleaned);

    return Word(
      word: parsed['word'],
      pronunciation: parsed['pronunciation'] ?? '',
      meaningTr: parsed['meaning_tr'],
      meaningEn: parsed['meaning_en'],
      examples: List<String>.from(parsed['examples'] ?? []),
      similarWords: List<String>.from(parsed['similarWords'] ?? []),
    );
  }
}
