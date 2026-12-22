import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/recipe.dart';

class CookbookProvider extends ChangeNotifier {
  static const _favoritesKey = 'favorite_recipe_ids';
  static const _shoppingKey = 'shopping_list_items';
  static const _historyKey = 'cook_history_entries';
  static const _customRecipesKey = 'custom_recipes_json';
  static const _geminiApiKeyKey = 'gemini_api_key';
  static const _geminiModelKey = 'gemini_model';

  List<Recipe> _bundledRecipes = [];
  List<Recipe> _customRecipes = [];
  Set<String> _favoriteIds = {};
  List<ShoppingItem> _shoppingList = [];
  List<CookHistoryEntry> _cookHistory = [];
  String _geminiApiKey = '';
  String _geminiModel = 'gemini-2.5-flash';
  bool _isLoading = true;
  String? _error;

  List<Recipe> get recipes => List.unmodifiable([..._customRecipes, ..._bundledRecipes]);
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);
  List<ShoppingItem> get shoppingList => List.unmodifiable(_shoppingList);
  List<CookHistoryEntry> get cookHistory => List.unmodifiable(_cookHistory);
  String get geminiApiKey => _geminiApiKey;
  String get geminiModel => _geminiModel;
  bool get hasGeminiApiKey => _geminiApiKey.trim().isNotEmpty;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<String> get categories {
    final cats = recipes.map((r) => r.category).toSet().toList()..sort();
    return ['All', ...cats];
  }

  List<Recipe> get favoriteRecipes =>
      recipes.where((r) => _favoriteIds.contains(r.id)).toList();

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final rawJson = await rootBundle.loadString('assets/data/recipes.json');
      final decoded = jsonDecode(rawJson) as List<dynamic>;
      _bundledRecipes = decoded
          .map((item) => Recipe.fromJson(item as Map<String, dynamic>))
          .toList();

      final prefs = await SharedPreferences.getInstance();
      _geminiApiKey = prefs.getString(_geminiApiKeyKey) ?? '';
      _geminiModel = prefs.getString(_geminiModelKey) ?? 'gemini-2.5-flash';

      final customRaw = prefs.getString(_customRecipesKey);
      if (customRaw != null && customRaw.isNotEmpty) {
        final list = jsonDecode(customRaw) as List<dynamic>;
        _customRecipes = list
            .map((item) => Recipe.fromJson(item as Map<String, dynamic>))
            .toList();
      }

      _favoriteIds = (prefs.getStringList(_favoritesKey) ?? const []).toSet();

      final shoppingRaw = prefs.getString(_shoppingKey);
      if (shoppingRaw != null && shoppingRaw.isNotEmpty) {
        final list = jsonDecode(shoppingRaw) as List<dynamic>;
        _shoppingList = list
            .map((item) => ShoppingItem.fromJson(item as Map<String, dynamic>))
            .toList();
      }

      final historyRaw = prefs.getString(_historyKey);
      if (historyRaw != null && historyRaw.isNotEmpty) {
        final list = jsonDecode(historyRaw) as List<dynamic>;
        _cookHistory = list
            .map((item) =>
                CookHistoryEntry.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      _error = 'Failed to load recipes: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setGeminiConfig({
    required String apiKey,
    required String model,
  }) async {
    _geminiApiKey = apiKey.trim();
    _geminiModel = model.trim().isEmpty ? 'gemini-2.5-flash' : model.trim();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_geminiApiKeyKey, _geminiApiKey);
    await prefs.setString(_geminiModelKey, _geminiModel);
  }

  Future<void> addCustomRecipe(Recipe recipe) async {
    _customRecipes.removeWhere((r) => r.id == recipe.id);
    _customRecipes.insert(0, recipe);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _customRecipesKey,
      jsonEncode(_customRecipes.map((r) => r.toJson()).toList()),
    );
  }

  bool isFavorite(String recipeId) => _favoriteIds.contains(recipeId);

  Future<void> toggleFavorite(String recipeId) async {
    if (_favoriteIds.contains(recipeId)) {
      _favoriteIds.remove(recipeId);
    } else {
      _favoriteIds.add(recipeId);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, _favoriteIds.toList());
  }

  Future<void> addToShoppingList(String itemName, {String? recipeTitle}) async {
    final trimmed = itemName.trim();
    if (trimmed.isEmpty) return;
    _shoppingList.insert(
      0,
      ShoppingItem(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        name: trimmed,
        recipeTitle: recipeTitle,
      ),
    );
    notifyListeners();
    await _saveShoppingList();
  }

  Future<void> addIngredientsToShoppingList(
    List<String> ingredients, {
    String? recipeTitle,
  }) async {
    for (final ingredient in ingredients) {
      final trimmed = ingredient.trim();
      if (trimmed.isEmpty) continue;
      _shoppingList.add(
        ShoppingItem(
          id: '${DateTime.now().microsecondsSinceEpoch}_${_shoppingList.length}',
          name: trimmed,
          recipeTitle: recipeTitle,
        ),
      );
    }
    notifyListeners();
    await _saveShoppingList();
  }

  Future<void> toggleShoppingItem(String id) async {
    final index = _shoppingList.indexWhere((i) => i.id == id);
    if (index == -1) return;
    _shoppingList[index] = _shoppingList[index].copyWith(
      checked: !_shoppingList[index].checked,
    );
    notifyListeners();
    await _saveShoppingList();
  }

  Future<void> removeShoppingItem(String id) async {
    _shoppingList.removeWhere((i) => i.id == id);
    notifyListeners();
    await _saveShoppingList();
  }

  Future<void> clearCheckedShoppingItems() async {
    _shoppingList.removeWhere((i) => i.checked);
    notifyListeners();
    await _saveShoppingList();
  }

  Future<void> logCooked(Recipe recipe) async {
    _cookHistory.insert(
      0,
      CookHistoryEntry(
        recipeId: recipe.id,
        recipeTitle: recipe.title,
        cookedAt: DateTime.now(),
      ),
    );
    if (_cookHistory.length > 50) {
      _cookHistory = _cookHistory.sublist(0, 50);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyKey,
      jsonEncode(_cookHistory.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clearUserData() async {
    _customRecipes.clear();
    _favoriteIds.clear();
    _shoppingList.clear();
    _cookHistory.clear();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_customRecipesKey);
    await prefs.remove(_favoritesKey);
    await prefs.remove(_shoppingKey);
    await prefs.remove(_historyKey);
  }

  Future<void> _saveShoppingList() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _shoppingKey,
      jsonEncode(_shoppingList.map((e) => e.toJson()).toList()),
    );
  }
}
