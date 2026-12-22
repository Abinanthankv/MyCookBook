import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../models/recipe.dart';
import '../providers/cookbook_provider.dart';
import '../utils/time_formatter.dart';

class CookingModeScreen extends StatefulWidget {
  final Recipe recipe;
  final int initialStepIndex;
  final String initialLanguage;

  const CookingModeScreen({
    super.key,
    required this.recipe,
    this.initialStepIndex = 0,
    this.initialLanguage = 'en',
  });

  @override
  State<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends State<CookingModeScreen> {
  late int _currentIndex;
  late String _language;
  YoutubePlayerController? _ytController;
  Timer? _countdownTimer;
  int _timerDurationSeconds = 0;
  int _remainingSeconds = 0;
  bool _timerRunning = false;
  final Map<int, Set<int>> _checkedStepIngredients = {};

  List<RecipeStep> get _steps => widget.recipe.localizedSteps(_language);
  RecipeStep get _currentStep => _steps[_currentIndex];

  @override
  void initState() {
    super.initState();
    _language = widget.initialLanguage;
    _currentIndex = widget.initialStepIndex.clamp(
      0,
      widget.recipe.steps.isEmpty ? 0 : widget.recipe.steps.length - 1,
    );
    _initVideoIfAvailable();
    _setupTimerForCurrentStep();
  }

  void _initVideoIfAvailable() {
    final url = widget.recipe.videoUrl;
    if (url == null || url.isEmpty) return;
    final videoId = YoutubePlayerController.convertUrlToId(url);
    if (videoId == null || videoId.isEmpty) return;

    final startSeconds =
        _steps.isNotEmpty ? _currentStep.videoTimestampSeconds : null;

    _ytController = YoutubePlayerController.fromVideoId(
      videoId: videoId,
      autoPlay: false,
      startSeconds: startSeconds?.toDouble(),
    );
  }

  void _setupTimerForCurrentStep() {
    _countdownTimer?.cancel();
    _timerRunning = false;
    if (_steps.isEmpty) {
      _timerDurationSeconds = 0;
      _remainingSeconds = 0;
      return;
    }
    final explicit = _currentStep.timerSeconds;
    final baseStep = widget.recipe.steps[_currentIndex];
    final parsed = explicit ??
        baseStep.timerSeconds ??
        TimeFormatter.parseStepDurationSeconds(
          '${baseStep.title} ${baseStep.description}',
        );
    _timerDurationSeconds = (parsed != null && parsed > 0) ? parsed : 0;
    _remainingSeconds = _timerDurationSeconds;
  }

  void _goToStep(int index) {
    if (index < 0 || index >= _steps.length) return;
    setState(() {
      _currentIndex = index;
      _setupTimerForCurrentStep();
    });

    final ts = _currentStep.videoTimestampSeconds;
    if (_ytController != null && ts != null) {
      _ytController!.seekTo(seconds: ts.toDouble(), allowSeekAhead: true);
    }
  }

  void _toggleLanguage() {
    setState(() {
      _language = _language == 'en' ? 'ta' : 'en';
    });
  }

  void _toggleTimer() {
    if (_timerDurationSeconds <= 0) return;
    if (_timerRunning) {
      _countdownTimer?.cancel();
      setState(() => _timerRunning = false);
      return;
    }
    if (_remainingSeconds <= 0) {
      _remainingSeconds = _timerDurationSeconds;
    }
    setState(() => _timerRunning = true);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _timerRunning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _language == 'ta'
                  ? 'படி ${_currentStep.step}-இன் டைமர் முடிந்தது!'
                  : 'Timer finished for Step ${_currentStep.step}!',
            ),
          ),
        );
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _resetTimer() {
    _countdownTimer?.cancel();
    setState(() {
      _timerRunning = false;
      _remainingSeconds = _timerDurationSeconds;
    });
  }

  Future<void> _finishCooking() async {
    await context.read<CookbookProvider>().logCooked(widget.recipe);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _language == 'ta'
              ? '"${widget.recipe.localizedTitle(_language)}" சமைத்ததாகப் பதிவு செய்யப்பட்டது!'
              : 'Logged "${widget.recipe.title}" as cooked!',
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _ytController?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalSteps = _steps.length;
    final isTamil = _language == 'ta';

    if (totalSteps == 0) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.recipe.localizedTitle(_language))),
        body: const Center(child: Text('No steps available for this recipe.')),
      );
    }

    final isFirst = _currentIndex == 0;
    final isLast = _currentIndex == totalSteps - 1;
    final progress = (_currentIndex + 1) / totalSteps;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isTamil
              ? 'படி ${_currentIndex + 1} / $totalSteps'
              : 'Step ${_currentIndex + 1} of $totalSteps',
        ),
        actions: [
          if (widget.recipe.hasTamil)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: _toggleLanguage,
                icon: const Icon(Icons.translate, size: 18),
                label: Text(isTamil ? 'English' : 'தமிழ்'),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(value: progress),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_ytController != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: YoutubePlayer(controller: _ytController!),
                  ),
                  if (_currentStep.videoTimestampSeconds != null) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ActionChip(
                        avatar: const Icon(Icons.replay, size: 16),
                        label: Text(
                          '${isTamil ? 'தொடக்கம்' : 'Step start'}: ${TimeFormatter.formatSeconds(_currentStep.videoTimestampSeconds!)}',
                        ),
                        onPressed: () {
                          final ts = _currentStep.videoTimestampSeconds!;
                          _ytController!.seekTo(
                            seconds: ts.toDouble(),
                            allowSeekAhead: true,
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
                Text(
                  _currentStep.title.isNotEmpty
                      ? _currentStep.title
                      : (isTamil
                          ? 'படி ${_currentStep.step}'
                          : 'Step ${_currentStep.step}'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _currentStep.description,
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                ),
                if (_currentStep.ingredients.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isTamil
                                ? 'இந்தப் படிக்குத் தேவையான பொருட்கள்'
                                : 'Step Ingredients',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          ..._currentStep.ingredients
                              .asMap()
                              .entries
                              .map((entry) {
                            final ingIndex = entry.key;
                            final ingText = entry.value;
                            final checkedSet = _checkedStepIngredients
                                .putIfAbsent(_currentIndex, () => <int>{});
                            final isChecked = checkedSet.contains(ingIndex);
                            return CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              value: isChecked,
                              onChanged: (val) {
                                setState(() {
                                  if (val == true) {
                                    checkedSet.add(ingIndex);
                                  } else {
                                    checkedSet.remove(ingIndex);
                                  }
                                });
                              },
                              title: Text(
                                ingText,
                                style: TextStyle(
                                  decoration: isChecked
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ],
                if (_currentStep.note != null &&
                    _currentStep.note!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: theme.colorScheme.tertiaryContainer
                        .withValues(alpha: 0.65),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.sticky_note_2_outlined,
                            color: theme.colorScheme.onTertiaryContainer,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isTamil ? 'வீடியோ குறிப்பு' : 'Video Note',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color:
                                        theme.colorScheme.onTertiaryContainer,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _currentStep.note!,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color:
                                        theme.colorScheme.onTertiaryContainer,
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
                if (_currentStep.tip != null &&
                    _currentStep.tip!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: theme.colorScheme.secondaryContainer
                        .withValues(alpha: 0.6),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _currentStep.tip!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (_timerDurationSeconds > 0) ...[
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Text(
                            '${isTamil ? 'டைமர்' : 'Step Timer'} (${TimeFormatter.formatSeconds(_timerDurationSeconds)})',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            TimeFormatter.formatCountdown(_remainingSeconds),
                            style: theme.textTheme.displaySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              FilledButton.icon(
                                onPressed: _toggleTimer,
                                icon: Icon(
                                  _timerRunning
                                      ? Icons.pause
                                      : Icons.play_arrow,
                                ),
                                label: Text(
                                  _timerRunning
                                      ? (isTamil ? 'நிறுத்து' : 'Pause')
                                      : (isTamil ? 'தொடங்கு' : 'Start'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              OutlinedButton.icon(
                                onPressed: _resetTimer,
                                icon: const Icon(Icons.replay),
                                label: Text(isTamil ? 'மீட்டமை' : 'Reset'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          isFirst ? null : () => _goToStep(_currentIndex - 1),
                      icon: const Icon(Icons.arrow_back),
                      label: Text(isTamil ? 'முந்தையது' : 'Previous'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: isLast
                          ? _finishCooking
                          : () => _goToStep(_currentIndex + 1),
                      icon: Icon(
                        isLast
                            ? Icons.check_circle_outline
                            : Icons.arrow_forward,
                      ),
                      label: Text(
                        isLast
                            ? (isTamil ? 'முடிந்தது' : 'Finish')
                            : (isTamil ? 'அடுத்த படி' : 'Next Step'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
