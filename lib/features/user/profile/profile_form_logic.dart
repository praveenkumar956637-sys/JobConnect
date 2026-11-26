const int maxSkills = 50;
const int maxSkillLength = 40;
const int maxEntries = 10;

String? validateFullName(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return 'Enter your full name';
  if (text.length < 2) return 'Name is too short';
  if (text.length > 80) return 'Name must be 80 characters or fewer';
  return null;
}

/// Phone is optional. Digits, spaces, dashes and a leading + are allowed.
String? validatePhone(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  if (!RegExp(r'^\+?[0-9 \-]{7,20}$').hasMatch(text)) {
    return 'Enter a valid phone number';
  }
  return null;
}

/// A link is optional, but when given it must be a full http(s) address.
String? validateOptionalLink(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  if (text.length > 1000) return 'Link is too long';
  final uri = Uri.tryParse(text);
  final ok = uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.isNotEmpty;
  return ok ? null : 'Enter a full link starting with https://';
}

String? validateMaxLength(String? value, int max, String label) {
  if ((value ?? '').trim().length > max) {
    return '$label must be $max characters or fewer';
  }
  return null;
}

String? validateRequired(String? value, String label, int max) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return 'Enter $label';
  if (text.length > max) return '$label must be $max characters or fewer';
  return null;
}

/// Adds skills typed by the user. "Flutter, Dart" adds two. Blank entries,
/// entries that are too long and duplicates (ignoring case) are skipped.
List<String> addSkills(List<String> current, String raw) {
  final result = [...current];
  for (final part in raw.split(RegExp(r'[,\n]'))) {
    final skill = part.trim();
    if (skill.isEmpty || skill.length > maxSkillLength) continue;
    if (result.length >= maxSkills) break;
    final exists =
        result.any((item) => item.toLowerCase() == skill.toLowerCase());
    if (!exists) result.add(skill);
  }
  return result;
}

/// Two skill lists combined without duplicates (ignoring case).
List<String> mergeSkills(List<String> first, List<String> second) {
  var result = <String>[];
  for (final skill in [...first, ...second]) {
    result = addSkills(result, skill);
  }
  return result;
}