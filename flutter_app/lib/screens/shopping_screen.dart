import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cookbook_provider.dart';

class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key});

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _addItem(CookbookProvider provider) {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    provider.addToShoppingList(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CookbookProvider>();
    final items = provider.shoppingList;
    final hasChecked = items.any((i) => i.checked);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Shopping List',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (hasChecked)
            TextButton(
              onPressed: provider.clearCheckedShoppingItems,
              child: const Text('Clear checked'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _addItem(provider),
                    decoration: const InputDecoration(
                      hintText: 'Add an ingredient or item...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () => _addItem(provider),
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Text('Your shopping list is empty.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: CheckboxListTile(
                          value: item.checked,
                          onChanged: (_) =>
                              provider.toggleShoppingItem(item.id),
                          title: Text(
                            item.name,
                            style: TextStyle(
                              decoration: item.checked
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: item.recipeTitle != null
                              ? Text(item.recipeTitle!)
                              : null,
                          secondary: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () =>
                                provider.removeShoppingItem(item.id),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
