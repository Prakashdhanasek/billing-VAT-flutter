import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;

/// Service for transliterating English text to regional languages (Manglish style)
/// Uses Google Input Tools API for transliteration
class TransliterationService {
  static final TransliterationService _instance =
      TransliterationService._internal();
  factory TransliterationService() => _instance;
  TransliterationService._internal();

  /// Language code mapping for Google Input Tools
  /// Format: itc (Input Tools Code)
  static const Map<String, String> _inputToolsLanguageCodes = {
    'malayalam': 'ml-t-i0-und',
    'hindi': 'hi-t-i0-und',
    'tamil': 'ta-t-i0-und',
    'telugu': 'te-t-i0-und',
    'kannada': 'kn-t-i0-und',
    'bengali': 'bn-t-i0-und',
    'gujarati': 'gu-t-i0-und',
    'marathi': 'mr-t-i0-und',
    'punjabi': 'pa-t-i0-und',
    'urdu': 'ur-t-i0-und',
    'arabic': 'ar-t-i0-und',
  };

  /// Get the Input Tools language code for a given language name
  String? getLanguageCode(String? languageName) {
    if (languageName == null || languageName.isEmpty) return null;
    return _inputToolsLanguageCodes[languageName.toLowerCase()];
  }

  /// Check if transliteration is supported for a language
  bool isSupported(String? languageName) {
    if (languageName == null || languageName.isEmpty) return false;
    return _inputToolsLanguageCodes.containsKey(languageName.toLowerCase());
  }

  /// Transliterate English text to the specified regional language
  /// Returns the transliterated text or original text if transliteration fails
  Future<String> transliterate(String text, String languageName) async {
    if (text.isEmpty) return text;

    final languageCode = getLanguageCode(languageName);
    if (languageCode == null) {
      log('Transliteration: Language not supported - $languageName');
      return text;
    }

    try {
      // Split text into words for better transliteration
      final words = text.split(' ');
      final transliteratedWords = <String>[];

      for (final word in words) {
        if (word.isEmpty) {
          transliteratedWords.add(word);
          continue;
        }

        final suggestions = await _getWordSuggestions(word, languageCode);
        // Use the first suggestion if available
        transliteratedWords.add(
          suggestions.isNotEmpty ? suggestions.first : word,
        );
      }

      final result = transliteratedWords.join(' ');
      log('Transliteration: "$text" -> "$result" (lang: $languageName)');
      return result;
    } catch (e) {
      log('Transliteration error: $e');
      return text;
    }
  }

  /// Get all transliteration suggestions for a text
  /// Returns a list of possible transliterations for the user to choose from
  Future<List<String>> getSuggestions(String text, String languageName) async {
    if (text.isEmpty) return [text];

    final languageCode = getLanguageCode(languageName);
    if (languageCode == null) {
      log('Transliteration: Language not supported - $languageName');
      return [text];
    }

    try {
      // For multi-word text, get suggestions for each word and combine
      final words = text.split(' ');
      if (words.length == 1) {
        final suggestions = await _getWordSuggestions(text, languageCode);
        return suggestions.isNotEmpty ? suggestions : [text];
      }

      // For multiple words, get suggestions for each word
      final wordSuggestions = <List<String>>[];
      for (final word in words) {
        if (word.isEmpty) {
          wordSuggestions.add(['']);
          continue;
        }
        final suggestions = await _getWordSuggestions(word, languageCode);
        wordSuggestions.add(suggestions.isNotEmpty ? suggestions : [word]);
      }

      // Generate combinations (limit to first suggestion for each word, but show alternatives)
      final result = <String>[];

      // First, add the default (first suggestion for each word)
      result.add(wordSuggestions.map((s) => s.first).join(' '));

      // Then add alternatives by varying one word at a time
      for (int i = 0; i < wordSuggestions.length; i++) {
        for (int j = 1; j < wordSuggestions[i].length && j < 5; j++) {
          final combination = <String>[];
          for (int k = 0; k < wordSuggestions.length; k++) {
            if (k == i) {
              combination.add(wordSuggestions[k][j]);
            } else {
              combination.add(wordSuggestions[k].first);
            }
          }
          final combinedText = combination.join(' ');
          if (!result.contains(combinedText)) {
            result.add(combinedText);
          }
        }
      }

      return result.take(10).toList(); // Limit to 10 suggestions
    } catch (e) {
      log('Transliteration suggestions error: $e');
      return [text];
    }
  }

  /// Get transliteration suggestions for a single word
  Future<List<String>> _getWordSuggestions(
    String word,
    String languageCode,
  ) async {
    try {
      final url = Uri.parse(
        'https://inputtools.google.com/request?'
        'text=${Uri.encodeComponent(word)}'
        '&itc=$languageCode'
        '&num=10'
        '&cp=0'
        '&cs=1'
        '&ie=utf-8'
        '&oe=utf-8'
        '&app=demopage',
      );

      final response = await http
          .get(url, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Response format: ["SUCCESS", [["input", ["suggestion1", "suggestion2", ...]]]]
        if (data is List &&
            data.isNotEmpty &&
            data[0] == 'SUCCESS' &&
            data.length > 1 &&
            data[1] is List &&
            (data[1] as List).isNotEmpty &&
            data[1][0] is List &&
            (data[1][0] as List).length > 1 &&
            data[1][0][1] is List) {
          final suggestions = (data[1][0][1] as List)
              .map((s) => s.toString())
              .toList();
          return suggestions;
        }
      }

      return [word];
    } catch (e) {
      log('Transliteration API error for word "$word": $e');
      return [word];
    }
  }

  /// Batch transliterate multiple texts
  Future<Map<String, String>> transliterateBatch(
    List<String> texts,
    String languageName,
  ) async {
    final results = <String, String>{};

    for (final text in texts) {
      results[text] = await transliterate(text, languageName);
    }

    return results;
  }
}
