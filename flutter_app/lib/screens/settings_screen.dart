import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cookbook_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_themes.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final cookbookProvider = context.read<CookbookProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Theme Preset',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          ...AppThemePreset.values.map(
            (preset) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: RadioListTile<AppThemePreset>(
                value: preset,
                groupValue: themeProvider.preset,
                onChanged: (value) {
                  if (value != null) themeProvider.setPreset(value);
                },
                title: Text(preset.label),
                subtitle: Text(preset.description),
                secondary: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(radius: 10, backgroundColor: preset.seedColor),
                    const SizedBox(width: 4),
                    CircleAvatar(
                        radius: 10, backgroundColor: preset.secondaryColor),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Appearance',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text('System'),
                icon: Icon(Icons.brightness_auto),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('Light'),
                icon: Icon(Icons.light_mode),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('Dark'),
                icon: Icon(Icons.dark_mode),
              ),
            ],
            selected: {themeProvider.themeMode},
            onSelectionChanged: (selection) {
              themeProvider.setThemeMode(selection.first);
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Data',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(Icons.delete_forever, color: theme.colorScheme.error),
              title: const Text('Clear saved data'),
              subtitle: const Text('Removes favorites, shopping list & history'),
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Clear saved data?'),
                    content: const Text(
                      'This will clear your favorites, shopping list, and cook history.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await cookbookProvider.clearUserData();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Saved data cleared')),
                    );
                  }
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
