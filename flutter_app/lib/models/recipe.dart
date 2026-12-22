class RecipeStep {
  final int step;
  final String title;
  final String description;
  final List<String> ingredients;
  final String? tip;
  final String? note;
  final int? timerSeconds;
  final int? videoTimestampSeconds;

  const RecipeStep({
    required this.step,
    required this.title,
    required this.description,
    this.ingredients = const [],
    this.tip,
    this.note,
    this.timerSeconds,
    this.videoTimestampSeconds,
  });

  factory RecipeStep.fromJson(Map<String, dynamic> json, {int? timestamp}) {
    return RecipeStep(
      step: (json['step'] as num?)?.toInt() ?? 1,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      ingredients: (json['ingredients'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      tip: json['tip'] as String?,
      note: json['note'] as String?,
      timerSeconds: (json['timerSeconds'] as num?)?.toInt(),
      videoTimestampSeconds:
          timestamp ?? (json['videoTimestampSeconds'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'step': step,
        'title': title,
        'description': description,
        if (ingredients.isNotEmpty) 'ingredients': ingredients,
        if (tip != null) 'tip': tip,
        if (note != null) 'note': note,
        if (timerSeconds != null) 'timerSeconds': timerSeconds,
      };
}

class RecipeTranslation {
  final String title;
  final String description;
  final List<String> ingredients;
  final List<RecipeStep> steps;

  const RecipeTranslation({
    required this.title,
    required this.description,
    required this.ingredients,
    required this.steps,
  });

  factory RecipeTranslation.fromJson(Map<String, dynamic> json) {
    final rawSteps = json['steps'] as List<dynamic>? ?? const [];
    return RecipeTranslation(
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      ingredients: (json['ingredients'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      steps: rawSteps
          .map((item) => RecipeStep.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'description': description,
        'ingredients': ingredients,
        'steps': steps.map((s) => s.toJson()).toList(),
      };
}

class Recipe {
  final String id;
  final String title;
  final String category;
  final String prepTime;
  final String cookTime;
  final int servings;
  final String difficulty;
  final String description;
  final String? imageUrl;
  final String? videoUrl;
  final List<String> ingredients;
  final List<RecipeStep> steps;
  final Map<String, RecipeTranslation> translations;

  const Recipe({
    required this.id,
    required this.title,
    required this.category,
    required this.prepTime,
    required this.cookTime,
    required this.servings,
    required this.difficulty,
    required this.description,
    this.imageUrl,
    this.videoUrl,
    required this.ingredients,
    required this.steps,
    this.translations = const {},
  });

  bool get hasTamil => translations.containsKey('ta');

  String localizedTitle(String lang) {
    if (lang != 'en' && translations[lang]?.title.isNotEmpty == true) {
      return translations[lang]!.title;
    }
    return title;
  }

  String localizedDescription(String lang) {
    if (lang != 'en' && translations[lang]?.description.isNotEmpty == true) {
      return translations[lang]!.description;
    }
    return description;
  }

  List<String> localizedIngredients(String lang) {
    if (lang != 'en' && translations[lang]?.ingredients.isNotEmpty == true) {
      return translations[lang]!.ingredients;
    }
    return ingredients;
  }

  List<RecipeStep> localizedSteps(String lang) {
    if (lang == 'en') return steps;
    final translated = translations[lang]?.steps;
    if (translated == null || translated.isEmpty) return steps;

    // Preserve video timestamps and explicit timerSeconds from the base steps
    // if the translation didn't repeat them.
    return List.generate(steps.length, (i) {
      final base = steps[i];
      if (i >= translated.length) return base;
      final t = translated[i];
      return RecipeStep(
        step: base.step,
        title: t.title.isNotEmpty ? t.title : base.title,
        description: t.description.isNotEmpty ? t.description : base.description,
        ingredients: t.ingredients.isNotEmpty ? t.ingredients : base.ingredients,
        tip: t.tip ?? base.tip,
        note: t.note ?? base.note,
        timerSeconds: t.timerSeconds ?? base.timerSeconds,
        videoTimestampSeconds: base.videoTimestampSeconds,
      );
    });
  }

  factory Recipe.fromJson(Map<String, dynamic> json) {
    final videoSteps = json['videoSteps'] as Map<String, dynamic>?;
    final videoUrl = videoSteps?['url'] as String?;
    final stepTimestamps = videoSteps?['steps'] as Map<String, dynamic>?;

    final rawSteps = json['steps'] as List<dynamic>? ?? const [];
    final parsedSteps = rawSteps.map((item) {
      final map = item as Map<String, dynamic>;
      final stepKey = '${map['step'] ?? ''}';
      final ts = (stepTimestamps?[stepKey] as num?)?.toInt();
      return RecipeStep.fromJson(map, timestamp: ts);
    }).toList();

    final rawTranslations = json['translations'] as Map<String, dynamic>?;
    final parsedTranslations = <String, RecipeTranslation>{};
    if (rawTranslations != null) {
      rawTranslations.forEach((key, value) {
        if (value is Map<String, dynamic>) {
          parsedTranslations[key] = RecipeTranslation.fromJson(value);
        }
      });
    }

    return Recipe(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled Recipe',
      category: json['category'] as String? ?? 'Other',
      prepTime: json['prepTime'] as String? ?? '-',
      cookTime: json['cookTime'] as String? ?? '-',
      servings: (json['servings'] as num?)?.toInt() ?? 2,
      difficulty: json['difficulty'] as String? ?? 'Easy',
      description: json['description'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      videoUrl: videoUrl,
      ingredients: (json['ingredients'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      steps: parsedSteps,
      translations: parsedTranslations,
    );
  }

  Map<String, dynamic> toJson() {
    final stepTimestamps = <String, int>{};
    for (final s in steps) {
      if (s.videoTimestampSeconds != null) {
        stepTimestamps['${s.step}'] = s.videoTimestampSeconds!;
      }
    }
    return {
      'id': id,
      'title': title,
      'category': category,
      'prepTime': prepTime,
      'cookTime': cookTime,
      'servings': servings,
      'difficulty': difficulty,
      'description': description,
      if (imageUrl != null) 'imageUrl': imageUrl,
      if (videoUrl != null && videoUrl!.isNotEmpty)
        'videoSteps': {
          'url': videoUrl,
          'steps': stepTimestamps,
        },
      'ingredients': ingredients,
      'steps': steps.map((s) => s.toJson()).toList(),
      if (translations.isNotEmpty)
        'translations': translations.map(
          (key, value) => MapEntry(key, value.toJson()),
        ),
    };
  }
}

class ShoppingItem {
  final String id;
  final String name;
  final bool checked;
  final String? recipeTitle;

  const ShoppingItem({
    required this.id,
    required this.name,
    this.checked = false,
    this.recipeTitle,
  });

  ShoppingItem copyWith({bool? checked}) {
    return ShoppingItem(
      id: id,
      name: name,
      checked: checked ?? this.checked,
      recipeTitle: recipeTitle,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'checked': checked,
        'recipeTitle': recipeTitle,
      };

  factory ShoppingItem.fromJson(Map<String, dynamic> json) => ShoppingItem(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        checked: json['checked'] as bool? ?? false,
        recipeTitle: json['recipeTitle'] as String?,
      );
}

class CookHistoryEntry {
  final String recipeId;
  final String recipeTitle;
  final DateTime cookedAt;

  const CookHistoryEntry({
    required this.recipeId,
    required this.recipeTitle,
    required this.cookedAt,
  });

  Map<String, dynamic> toJson() => {
        'recipeId': recipeId,
        'recipeTitle': recipeTitle,
        'cookedAt': cookedAt.toIso8601String(),
      };

  factory CookHistoryEntry.fromJson(Map<String, dynamic> json) =>
      CookHistoryEntry(
        recipeId: json['recipeId'] as String? ?? '',
        recipeTitle: json['recipeTitle'] as String? ?? '',
        cookedAt: DateTime.tryParse(json['cookedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
