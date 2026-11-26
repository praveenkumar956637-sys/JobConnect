/// Normalizes a skill for comparison: trimmed, lower case, single spaces.
/// "Java" and "JavaScript" stay different; only spelling/case differences match.
String normalizeSkill(String skill) {
  return skill.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}

/// Splits "Flutter, Dart\nFirebase" into a clean list without duplicates
/// (case-insensitive), keeping the first spelling of each skill.
List<String> parseSkills(String input) {
  final seen = <String>{};
  final result = <String>[];
  for (final part in input.split(RegExp(r'[,\n]'))) {
    final skill = part.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (skill.isEmpty) continue;
    if (seen.add(normalizeSkill(skill))) result.add(skill);
  }
  return result;
}