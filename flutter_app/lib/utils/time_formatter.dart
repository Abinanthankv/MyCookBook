class TimeFormatter {
  /// Formats a duration in seconds into human-readable text.
  /// Examples:
  ///   45  -> "45 sec"
  ///   60  -> "1 min"
  ///   120 -> "2 min"
  ///   126 -> "2 min 6 sec"
  ///   3660 -> "1 hr 1 min"
  static String formatSeconds(int totalSeconds) {
    if (totalSeconds <= 0) return '0 sec';

    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    final parts = <String>[];
    if (hours > 0) parts.add('$hours hr');
    if (minutes > 0) parts.add('$minutes min');
    if (seconds > 0 && hours == 0) parts.add('$seconds sec');
    return parts.join(' ');
  }

  /// Formats a countdown timer as MM:SS (or HH:MM:SS when >= 1 hour).
  static String formatCountdown(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final hours = safe ~/ 3600;
    final minutes = (safe % 3600) ~/ 60;
    final seconds = safe % 60;

    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      final hh = hours.toString().padLeft(2, '0');
      return '$hh:$mm:$ss';
    }
    return '$mm:$ss';
  }

  /// Attempts to extract a cooking duration in seconds from step text.
  /// Handles phrases like "2–3 minutes", "10 min", "90 seconds", "1 hour".
  static int? parseStepDurationSeconds(String text) {
    final lower = text.toLowerCase();
    final regex = RegExp(
      r'(\d+(?:\.\d+)?)\s*(?:[-–—to]+\s*(\d+(?:\.\d+)?)\s*)?(hours?|hrs?|hr|minutes?|mins?|min|seconds?|secs?|sec)\b',
    );
    final match = regex.firstMatch(lower);
    if (match == null) return null;

    final firstVal = double.tryParse(match.group(1) ?? '');
    if (firstVal == null || firstVal <= 0) return null;
    final unit = match.group(3) ?? '';

    if (unit.startsWith('h')) {
      return (firstVal * 3600).round();
    } else if (unit.startsWith('m')) {
      return (firstVal * 60).round();
    } else {
      return firstVal.round();
    }
  }
}
