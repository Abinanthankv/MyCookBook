import 'package:flutter/material.dart';

enum AppThemePreset {
  freshHarvest(
    label: 'Fresh Harvest',
    description: 'Organic greens and coral oranges',
    seedColor: Color(0xFF2E7D32),
    secondaryColor: Color(0xFFFF7043),
  ),
  modernBistro(
    label: 'Modern Bistro',
    description: 'Sophisticated purples and mint accents',
    seedColor: Color(0xFF6750A4),
    secondaryColor: Color(0xFF26A69A),
  ),
  cinnamonSpice(
    label: 'Cinnamon & Spice',
    description: 'Warm terracotta and cream kitchen tones',
    seedColor: Color(0xFFBF5B3B),
    secondaryColor: Color(0xFFD4A373),
  );

  final String label;
  final String description;
  final Color seedColor;
  final Color secondaryColor;

  const AppThemePreset({
    required this.label,
    required this.description,
    required this.seedColor,
    required this.secondaryColor,
  });

  ThemeData buildTheme(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      secondary: secondaryColor,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}
