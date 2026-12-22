import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cookbook_provider.dart';
import 'recipe_detail_screen.dart';

class CollectionsScreen extends StatelessWidget {
  const CollectionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CookbookProvider>();
    final favorites = provider.favoriteRecipes;
    final history = provider.cookHistory;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Collections',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.favorite_outline), text: 'Favorites'),
              Tab(icon: Icon(Icons.history), text: 'Cook History'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            favorites.isEmpty
                ? const Center(
                    child: Text('No favorite recipes yet. Tap a heart to save!'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: favorites.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final recipe = favorites[index];
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.restaurant_menu),
                          title: Text(recipe.title),
                          subtitle:
                              Text('${recipe.category} • ${recipe.cookTime}'),
                          trailing: IconButton(
                            icon: Icon(
                              Icons.favorite,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            onPressed: () => provider.toggleFavorite(recipe.id),
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  RecipeDetailScreen(recipe: recipe),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
            history.isEmpty
                ? const Center(
                    child: Text(
                      'No cook history yet. Mark a recipe cooked to log it!',
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: history.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final entry = history[index];
                      final d = entry.cookedAt;
                      final dateLabel =
                          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.check_circle_outline),
                          title: Text(entry.recipeTitle),
                          subtitle: Text('Cooked on $dateLabel'),
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }
}
