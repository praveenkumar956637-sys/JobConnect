class Validators {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your email address';
    if (!_emailRegex.hasMatch(text)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Enter your password';
    if (text.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  /// A required text field with a maximum length.
  static String? requiredText(String? value, String label, {int max = 200}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter $label';
    if (text.length > max) return '$label must be at most $max characters';
    return null;
  }

  /// An optional web link. Empty is fine; otherwise it must be http(s).
  static String? optionalUrl(String? value, {int max = 300}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    if (text.length > max) return 'Link must be at most $max characters';
    final uri = Uri.tryParse(text);
    final valid = uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.contains('.');
    return valid ? null : 'Enter a full link starting with http:// or https://';
  }
}