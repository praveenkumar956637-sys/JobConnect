/// Exact spellings that mean the same skill. Kept short and visible on
/// purpose: nothing is guessed from similar-looking words, so
/// "Java" never matches "JavaScript".
const Map<String, String> _aliases = {
  'js': 'javascript',
  'ts': 'typescript',
  'reactjs': 'react',
  'react.js': 'react',
  'node': 'nodejs',
  'node.js': 'nodejs',
  'py': 'python',
  'postgres': 'postgresql',
  'ml': 'machine learning',
  'ui design': 'ui/ux design',
  'ux design': 'ui/ux design',
};

const int maxSkillCount = 50;
const int maxSkillLength = 40;

/// Lower-cases, trims, collapses spaces and applies the alias table.
String normalizeSkillName(String skill) {
  final cleaned = skill.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  return _aliases[cleaned] ?? cleaned;
}

/// Returns a message when [input] cannot be added to [current], else null.
String? validateNewSkill(List<String> current, String input) {
  final cleaned = input.trim();
  if (cleaned.isEmpty) return 'Type a skill first.';
  if (cleaned.length > maxSkillLength) {
    return 'Keep a skill to $maxSkillLength characters or fewer.';
  }
  if (current.length >= maxSkillCount) {
    return 'You can keep up to $maxSkillCount skills.';
  }
  final key = normalizeSkillName(cleaned);
  if (current.any((skill) => normalizeSkillName(skill) == key)) {
    return 'You already have that skill.';
  }
  return null;
}

/// Tidies a skill for saving: trimmed, single spaces.
String cleanSkill(String input) => input.trim().replaceAll(RegExp(r'\s+'), ' ');

enum MatchLevel {
  strong('Strong match'),
  partial('Partial match'),
  low('Low match');

  const MatchLevel(this.label);
  final String label;
}

class SkillMatch {
  const SkillMatch({
    required this.matched,
    required this.missing,
    required this.percent,
    required this.level,
  });

  /// Required skills you have (shown as the job lists them).
  final List<String> matched;

  /// Required skills you do not have yet: your skill gap.
  final List<String> missing;

  /// Null when the job lists no required skills.
  final int? percent;
  final MatchLevel? level;

  bool get hasScore => percent != null;
}

/// Compares your skills with a job's required skills.
SkillMatch matchSkills({
  required List<String> userSkills,
  required List<String> requiredSkills,
}) {
  final owned = userSkills.map(normalizeSkillName).toSet();
  final seen = <String>{};
  final matched = <String>[];
  final missing = <String>[];

  for (final skill in requiredSkills) {
    final key = normalizeSkillName(skill);
    if (key.isEmpty || !seen.add(key)) continue;
    if (owned.contains(key)) {
      matched.add(skill.trim());
    } else {
      missing.add(skill.trim());
    }
  }

  final total = matched.length + missing.length;
  if (total == 0) {
    return const SkillMatch(
        matched: [], missing: [], percent: null, level: null);
  }
  final percent = (matched.length * 100 / total).round();
  final level = percent >= 75
      ? MatchLevel.strong
      : percent >= 40
          ? MatchLevel.partial
          : MatchLevel.low;
  return SkillMatch(
    matched: matched,
    missing: missing,
    percent: percent,
    level: level,
  );
}