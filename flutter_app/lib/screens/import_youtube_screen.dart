import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/recipe.dart';
import '../providers/cookbook_provider.dart';
import '../services/gemini_recipe_service.dart';
import 'recipe_detail_screen.dart';
import 'settings_screen.dart';

class ImportYouTubeScreen extends StatefulWidget {
  const ImportYouTubeScreen({super.key});

  @override
  State<ImportYouTubeScreen> createState() => _ImportYouTubeScreenState();
}

class _ImportYouTubeScreenState extends State<ImportYouTubeScreen> {
  final _urlController = TextEditingController();
  bool _isLoading = false;
  String? _error;
  Recipe? _extractedRecipe;
  String? _rawJson;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _extract() async {
    final provider = context.read<CookbookProvider>();
    setState(() {
      _isLoading = true;
      _error = null;
      _extractedRecipe = null;
      _rawJson = null;
    });

    try {
      final result = await GeminiRecipeService.extractFromYouTube(
        apiKey: provider.geminiApiKey,
        youtubeUrl: _urlController.text,
        model: provider.geminiModel,
      );
      if (!mounted) return;
      setState(() {
        _extractedRecipe = result.recipe;
        _rawJson = result.rawJson;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveRecipe() async {
    final recipe = _extractedRecipe;
    if (recipe == null) return;
    final provider = context.read<CookbookProvider>();
    await provider.addCustomRecipe(recipe);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved "${recipe.title}"!')),
    );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe: recipe)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CookbookProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Import from YouTube'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!provider.hasGeminiApiKey)
            Card(
              color: theme.colorScheme.errorContainer,
              child: ListTile(
                leading: Icon(
                  Icons.key_off_outlined,
                  color: theme.colorScheme.onErrorContainer,
                ),
                title: Text(
                  'Gemini API key required',
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
                subtitle: Text(
                  'Add your key in Settings to extract recipes from YouTube.',
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
                trailing: FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                  child: const Text('Open Settings'),
                ),
              ),
            ),
          if (!provider.hasGeminiApiKey) const SizedBox(height: 12),
          TextField(
            controller: _urlController,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.go,
            onSubmitted: (_) => _isLoading ? null : _extract(),
            decoration: const InputDecoration(
              labelText: 'YouTube Video URL',
              hintText: 'https://www.youtube.com/watch?v=...',
              prefixIcon: Icon(Icons.play_circle_outline),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _isLoading ? null : _extract,
            icon: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome),
            label: Text(
              _isLoading
                  ? 'Watching video with ${provider.geminiModel}...'
                  : 'Extract Recipe JSON',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Card(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _error!,
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
              ),
            ),
          ],
          if (_extractedRecipe != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _extractedRecipe!.title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_extractedRecipe!.category} • ${_extractedRecipe!.ingredients.length} ingredients • ${_extractedRecipe!.steps.length} steps',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _saveRecipe,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save to MyCookBook'),
                    ),
                  ],
                ),
              ),
            ),
            if (_rawJson != null) ...[
              const SizedBox(height: 12),
              Text(
                'Extracted JSON',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(
                    _rawJson!,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
