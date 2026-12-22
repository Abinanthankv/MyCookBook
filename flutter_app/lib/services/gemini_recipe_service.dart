import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/recipe.dart';

class GeminiRecipeService {
  static const List<String> supportedModels = [
    'gemini-2.5-flash',
    'gemini-2.5-pro',
    'gemini-2.0-flash',
  ];

  static const String _prompt = '''
Watch this cooking YouTube video carefully and extract the recipe in BOTH English and Tamil as strict JSON matching this exact schema:
{
  "id": "kebab-case-slug",
  "title": "Recipe Title in English",
  "category": "Breakfast|Lunch|Dinner|Beverages|Desserts|Snacks",
  "prepTime": "10 min",
  "cookTime": "20 min",
  "servings": 2,
  "difficulty": "Easy|Medium|Hard",
  "description": "One sentence summary of the dish in English.",
  "ingredients": ["exact quantity unit ingredient (e.g. 2 level tbsp chana dal)", "..."],
  "steps": [
    {
      "step": 1,
      "title": "Short step title",
      "description": "Clear instruction for this step.",
      "ingredients": ["exact quantity unit ingredient used ONLY in this step", "..."],
      "tip": "Optional helpful tip or null",
      "note": "Specific things, cues, flame level, or warnings mentioned in the video for this step, or null",
      "timerSeconds": 120
    }
  ],
  "translations": {
    "ta": {
      "title": "Recipe Title in Tamil",
      "description": "One sentence summary in Tamil.",
      "ingredients": ["exact quantity and ingredients translated into Tamil", "..."],
      "steps": [
        {
          "step": 1,
          "title": "Short step title in Tamil",
          "description": "Clear instruction in Tamil.",
          "ingredients": ["step-specific ingredients with exact quantities in Tamil", "..."],
          "tip": "Optional helpful tip in Tamil or null",
          "note": "Video note translated into Tamil or null"
        }
      ]
    }
  },
  "videoSteps": {
    "url": "<the youtube url>",
    "steps": {
      "1": 0
    }
  }
}
CRITICAL RULES:
- Per-step "ingredients": For every step that adds, roasts, blends, or uses ingredients, list EACH ingredient separately with its exact spoken or on-screen measurement (tablespoon/tbsp, teaspoon/tsp, level, heaped, cup, pinch, grams, count, etc.). Never merge multiple ingredients into one string.
- Timestamps in "videoSteps.steps": MUST be the EXACT START second when that step BEGINS in the video (when the cook first starts that action), NEVER the end of the step or when showing the finished result. Convert MM:SS accurately as (MM * 60 + SS). Timestamps must be strictly non-decreasing (step 1 <= step 2 <= step 3 ...).
- If the video mentions a specific timing for a step (e.g. roast for 2 minutes, boil for 90 seconds), set "timerSeconds" to that duration in whole seconds (otherwise null).
- If the video mentions specific cues, substitutions, flame levels, or warnings in a step (e.g. "keep flame low", "do not turn black"), put them in "note".
- Always include the full Tamil translation under translations.ta matching every ingredient and every step (including per-step ingredients).
Return ONLY valid JSON with no markdown code fences.
''';

  static Future<({Recipe recipe, String rawJson})> extractFromYouTube({
    required String apiKey,
    required String youtubeUrl,
    String model = 'gemini-2.5-flash',
  }) async {
    final trimmedKey = apiKey.trim();
    final trimmedUrl = youtubeUrl.trim();
    if (trimmedKey.isEmpty) {
      throw Exception('Please add your Gemini API key in Settings first.');
    }
    if (trimmedUrl.isEmpty ||
        (!trimmedUrl.contains('youtube.com') &&
            !trimmedUrl.contains('youtu.be'))) {
      throw Exception('Please enter a valid YouTube video URL.');
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$trimmedKey',
    );

    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {
              'fileData': {
                'fileUri': trimmedUrl,
              },
            },
            {
              'text': '$_prompt\nYouTube URL: $trimmedUrl',
            },
          ],
        },
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
        'temperature': 0.2,
      },
    });

    final response = await http.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: body,
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Gemini API error (${response.statusCode})';
      try {
        final err = jsonDecode(response.body) as Map<String, dynamic>;
        final detail = (err['error'] as Map<String, dynamic>?)?['message'];
        if (detail is String && detail.isNotEmpty) {
          message = detail;
        }
      } catch (_) {}
      throw Exception(message);
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('No response returned by Gemini.');
    }

    final content =
        (candidates.first as Map<String, dynamic>)['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    final rawText = (parts?.first as Map<String, dynamic>?)?['text'] as String?;
    if (rawText == null || rawText.trim().isEmpty) {
      throw Exception('Gemini returned an empty response.');
    }

    final cleaned = rawText
        .trim()
        .replaceFirst(RegExp(r'^```json\s*'), '')
        .replaceFirst(RegExp(r'^```\s*'), '')
        .replaceFirst(RegExp(r'\s*```$'), '')
        .trim();

    final decodedRecipe = jsonDecode(cleaned) as Map<String, dynamic>;
    decodedRecipe.putIfAbsent(
      'id',
      () => 'yt-${DateTime.now().millisecondsSinceEpoch}',
    );
    final videoSteps = decodedRecipe['videoSteps'] as Map<String, dynamic>?;
    if (videoSteps != null) {
      videoSteps['url'] = trimmedUrl;
    } else {
      decodedRecipe['videoSteps'] = {'url': trimmedUrl, 'steps': {}};
    }

    final prettyJson = const JsonEncoder.withIndent('  ').convert(decodedRecipe);
    return (recipe: Recipe.fromJson(decodedRecipe), rawJson: prettyJson);
  }
}
