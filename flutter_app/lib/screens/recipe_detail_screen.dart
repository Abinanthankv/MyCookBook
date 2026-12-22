import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/recipe.dart';
import '../providers/cookbook_provider.dart';
import '../utils/time_formatter.dart';
import 'cooking_mode_screen.dart';

class RecipeDetailScreen extends StatelessWidget {
  final Recipe recipe;

  const RecipeDetailScreen({super.key, required this.recipe});

  Future<void> _openVideo(BuildContext context, {int? startSeconds}) async {
    final url = recipe.videoUrl;
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(
      startSeconds != null && !url.contains('t=')
          ? '$url${url.contains('?') ? '&' : '?'}t=$startSeconds'
          : url,
    );
    if (uri == null) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open video link.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CookbookProvider>();
    final isFavorite = provider.isFavorite(recipe.id);
    final theme = Theme.of(context);

    final ingredientsSection = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Ingredients',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    provider.addIngredientsToShoppingList(
                      recipe.ingredients,
                      recipeTitle: recipe.title,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Added all ingredients to shopping list'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_shopping_cart, size: 18),
                  label: const Text('Add all'),
                ),
              ],
            ),
            const Divider(),
            ...recipe.ingredients.map(
              (ingredient) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.circle, size: 8),
                title: Text(ingredient),
                trailing: IconButton(
                  icon: const Icon(Icons.add, size: 18),
                  tooltip: 'Add to shopping list',
                  onPressed: () {
                    provider.addToShoppingList(
                      ingredient,
                      recipeTitle: recipe.title,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Added "$ingredient"')),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final stepsSection = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Instructions',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ...recipe.steps.map(
              (step) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Text(
                        '${step.step}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (step.title.isNotEmpty)
                            Text(
                              step.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          const SizedBox(height: 2),
                          Text(step.description),
                          if (step.tip != null && step.tip!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.secondaryContainer
                                    .withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.lightbulb_outline,
                                    size: 16,
                                    color:
                                        theme.colorScheme.onSecondaryContainer,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      step.tip!,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme
                                            .colorScheme.onSecondaryContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (recipe.videoUrl != null &&
                              step.videoTimestampSeconds != null)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () {
                                  final idx = recipe.steps.indexOf(step);
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => CookingModeScreen(
                                        recipe: recipe,
                                        initialStepIndex: idx >= 0 ? idx : 0,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.play_circle_outline,
                                    size: 18),
                                label: Text(
                                  'Watch step (${TimeFormatter.formatSeconds(step.videoTimestampSeconds!)})',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(recipe.title),
        actions: [
          if (recipe.videoUrl != null && recipe.videoUrl!.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.play_circle_outline),
              tooltip: 'Watch Video',
              onPressed: () => _openVideo(context),
            ),
          IconButton(
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? theme.colorScheme.error : null,
            ),
            tooltip: isFavorite ? 'Remove from favorites' : 'Save to favorites',
            onPressed: () => provider.toggleFavorite(recipe.id),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CookingModeScreen(recipe: recipe),
            ),
          );
        },
        icon: const Icon(Icons.play_arrow),
        label: const Text('Start Cooking'),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 840;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              isWide ? 24 : 16,
              8,
              isWide ? 24 : 16,
              96,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (recipe.imageUrl != null && recipe.imageUrl!.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: AspectRatio(
                      aspectRatio: isWide ? 2.8 : 1.7,
                      child: Image.network(
                        recipe.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: theme.colorScheme.primaryContainer,
                          child: const Center(
                            child: Icon(Icons.restaurant_menu, size: 48),
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  recipe.description,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(
                      avatar: const Icon(Icons.category_outlined, size: 16),
                      label: Text(recipe.category),
                    ),
                    Chip(
                      avatar: const Icon(Icons.timer_outlined, size: 16),
                      label: Text('Prep: ${recipe.prepTime}'),
                    ),
                    Chip(
                      avatar: const Icon(Icons.local_fire_department_outlined,
                          size: 16),
                      label: Text('Cook: ${recipe.cookTime}'),
                    ),
                    Chip(
                      avatar: const Icon(Icons.people_outline, size: 16),
                      label: Text('${recipe.servings} servings'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 4, child: ingredientsSection),
                      const SizedBox(width: 16),
                      Expanded(flex: 6, child: stepsSection),
                    ],
                  )
                else ...[
                  ingredientsSection,
                  const SizedBox(height: 16),
                  stepsSection,
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
