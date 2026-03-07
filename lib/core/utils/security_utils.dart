// Security utilities for authentication flows.
// Addresses CVE-JI-010 (password complexity), CVE-JI-012 (rate limiting),
// and CVE-JI-013 (error sanitization).

// ============================================================
// CVE-JI-010: Password Complexity Validation
// ============================================================

class PasswordValidator {
  static const int minLength = 8;

  /// Validates password complexity. Returns null if valid, or error message.
  static String? validate(String? password) {
    if (password == null || password.isEmpty) {
      return 'Password is required';
    }
    if (password.length < minLength) {
      return 'Password must be at least $minLength characters';
    }
    if (!password.contains(RegExp(r'[A-Z]'))) {
      return 'Password must contain an uppercase letter';
    }
    if (!password.contains(RegExp(r'[a-z]'))) {
      return 'Password must contain a lowercase letter';
    }
    if (!password.contains(RegExp(r'[0-9]'))) {
      return 'Password must contain a number';
    }
    return null;
  }
}

// ============================================================
// CVE-JI-012: Client-Side Rate Limiter
// ============================================================

class LoginRateLimiter {
  int _failedAttempts = 0;
  DateTime? _lockoutUntil;

  static const int maxAttempts = 5;
  static const List<int> backoffSeconds = [0, 2, 5, 10, 30, 60];

  /// Check if currently locked out. Returns remaining seconds, or 0.
  int get lockoutRemaining {
    if (_lockoutUntil == null) return 0;
    final remaining = _lockoutUntil!.difference(DateTime.now()).inSeconds;
    if (remaining <= 0) {
      _lockoutUntil = null;
      return 0;
    }
    return remaining;
  }

  bool get isLocked => lockoutRemaining > 0;

  /// Record a failed attempt and set lockout if needed.
  void recordFailure() {
    _failedAttempts++;
    final backoffIndex =
        _failedAttempts.clamp(0, backoffSeconds.length - 1);
    final seconds = backoffSeconds[backoffIndex];
    if (seconds > 0) {
      _lockoutUntil = DateTime.now().add(Duration(seconds: seconds));
    }
  }

  /// Reset on successful login.
  void reset() {
    _failedAttempts = 0;
    _lockoutUntil = null;
  }

  /// User-friendly message when rate limited.
  String get lockoutMessage =>
      'Too many failed attempts. Try again in ${lockoutRemaining}s.';
}

// ============================================================
// CVE-JI-013: Error Message Sanitizer
// ============================================================

class ErrorSanitizer {
  /// Convert raw exceptions into safe, user-friendly messages.
  static String sanitize(Object error) {
    final message = error.toString().toLowerCase();

    if (message.contains('invalid login credentials') ||
        message.contains('invalid_credentials')) {
      return 'Invalid email or password. Please try again.';
    }
    if (message.contains('email not confirmed')) {
      return 'Please verify your email address before signing in.';
    }
    if (message.contains('user not found') ||
        message.contains('no user found')) {
      return 'No account found with this email.';
    }
    if (message.contains('network') ||
        message.contains('socket') ||
        message.contains('connection')) {
      return 'Network error. Please check your connection.';
    }
    if (message.contains('too many requests') ||
        message.contains('rate limit')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    if (message.contains('user already exists') ||
        message.contains('already registered')) {
      return 'An account with this email already exists. Try signing in.';
    }
    if (message.contains('weak password')) {
      return 'Password is too weak. Use at least 8 characters with mixed case and numbers.';
    }
    if (message.contains('access denied') ||
        message.contains('security personnel only')) {
      return 'Access denied. Security personnel only.';
    }
    if (message.contains('pending approval')) {
      return 'Your account is pending approval.';
    }
    if (message.contains('profile not found')) {
      return 'Account setup incomplete. Please complete your profile.';
    }

    // Generic fallback — never expose raw errors
    return 'Something went wrong. Please try again later.';
  }
}
