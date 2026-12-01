/// Client-side rate limiter for auth operations
/// Prevents abuse and respects Firebase rate limits
class AuthRateLimiter {
  static final Map<String, List<DateTime>> _attempts = {};
  static const int _maxAttempts = 3;
  static const Duration _window = Duration(minutes: 15);

  /// Check if email can be used for auth action
  static bool canAttempt(String email) {
    final now = DateTime.now();
    final key = email.toLowerCase().trim();
    final attempts = _attempts[key] ?? [];
    final recent = attempts.where((t) => now.difference(t) < _window).toList();
    return recent.length < _maxAttempts;
  }

  /// Record an attempt
  static void recordAttempt(String email) {
    final key = email.toLowerCase().trim();
    final now = DateTime.now();
    _attempts[key] = [
      ...(_attempts[key] ?? []).where((t) => now.difference(t) < _window),
      now,
    ];
  }

  /// Get remaining attempts
  static int remainingAttempts(String email) {
    final now = DateTime.now();
    final key = email.toLowerCase().trim();
    final attempts = _attempts[key] ?? [];
    final recent = attempts.where((t) => now.difference(t) < _window).length;
    return (_maxAttempts - recent).clamp(0, _maxAttempts);
  }

  /// Get cooldown remaining
  static Duration? cooldownRemaining(String email) {
    final now = DateTime.now();
    final key = email.toLowerCase().trim();
    final attempts = _attempts[key] ?? [];
    final recent = attempts.where((t) => now.difference(t) < _window).toList();
    if (recent.length < _maxAttempts) return null;
    final oldest = recent.reduce((a, b) => a.isBefore(b) ? a : b);
    final expiry = oldest.add(_window);
    return expiry.isAfter(now) ? expiry.difference(now) : null;
  }

  static void clear(String email) {
    _attempts.remove(email.toLowerCase().trim());
  }
}