import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cookbook_provider.dart';
import '../providers/theme_provider.dart';
import '../services/gemini_recipe_service.dart';
import '../services/update_service.dart';
import '../theme/app_themes.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _apiKeyController = TextEditingController();
  bool _obscureKey = true;
  bool _initialized = false;
  String _selectedModel = GeminiRecipeService.supportedModels.first;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final provider = context.read<CookbookProvider>();
      _apiKeyController.text = provider.geminiApiKey;
      _selectedModel = GeminiRecipeService.supportedModels
              .contains(provider.geminiModel)
          ? provider.geminiModel
          : GeminiRecipeService.supportedModels.first;
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _saveGeminiSettings() async {
    final provider = context.read<CookbookProvider>();
    await provider.setGeminiConfig(
      apiKey: _apiKeyController.text,
      model: _selectedModel,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gemini API settings saved')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final cookbookProvider = context.watch<CookbookProvider>();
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
            'Gemini AI (YouTube Recipe Import)',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Enter your Google Gemini API key to watch YouTube cooking videos and extract structured recipe JSON directly on your device.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _apiKeyController,
                    obscureText: _obscureKey,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: 'Gemini API Key',
                      hintText: 'AIza...',
                      prefixIcon: const Icon(Icons.key_outlined),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureKey
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () =>
                            setState(() => _obscureKey = !_obscureKey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedModel,
                    decoration: const InputDecoration(
                      labelText: 'Google Model',
                      prefixIcon: Icon(Icons.auto_awesome_outlined),
                    ),
                    items: GeminiRecipeService.supportedModels
                        .map(
                          (m) => DropdownMenuItem(value: m, child: Text(m)),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedModel = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (cookbookProvider.hasGeminiApiKey)
                        Chip(
                          avatar: Icon(
                            Icons.check_circle,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                          label: const Text('Key saved'),
                        ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: _saveGeminiSettings,
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('Save API Key'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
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
              leading:
                  Icon(Icons.delete_forever, color: theme.colorScheme.error),
              title: const Text('Clear saved data'),
              subtitle: const Text(
                'Removes imported recipes, favorites, shopping list & history',
              ),
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Clear saved data?'),
                    content: const Text(
                      'This will clear your imported recipes, favorites, shopping list, and cook history.',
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
          const SizedBox(height: 24),
          Text(
            'About & Updates',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('Mycookbook'),
                  subtitle: Text('Version v${UpdateService.currentVersion}'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.article_outlined),
                  title: const Text('Changelog'),
                  subtitle: const Text('See what changed in this version'),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text(
                        'Changelog (v${UpdateService.currentVersion})',
                      ),
                      content: const SingleChildScrollView(
                        child: Text(
                          '• Adaptive Material 3 UI for phones, foldables, and tablets\n'
                          '• Theme presets: Fresh Harvest, Modern Bistro, Cinnamon & Spice\n'
                          '• Gemini API key settings & YouTube recipe JSON importer\n'
                          '• In-app YouTube playback with step-by-step Cooking Mode\n'
                          '• Built-in countdown timer & human-readable timestamps\n'
                          '• In-app OTA update checks via GitHub Releases',
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.system_update_alt),
                  title: const Text('Check for updates'),
                  subtitle: const Text('Check GitHub Releases for a newer version'),
                  onTap: () async {
                    final update = await UpdateService.checkForUpdate();
                    if (!context.mounted) return;
                    if (update != null) {
                      await UpdateService.showUpdateDialog(context, update);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'You are on the latest version (v${UpdateService.currentVersion}).',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
