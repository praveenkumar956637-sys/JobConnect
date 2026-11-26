/// "Good morning", "Good afternoon" or "Good evening".
String greetingFor(DateTime now) {
  final hour = now.hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

List<String> _words(String name) => [
      for (final part in name.trim().split(RegExp(r'\s+')))
        if (part.isNotEmpty) part,
    ];

/// The first word of a name, or an empty string.
String firstNameOf(String name) {
  final words = _words(name);
  return words.isEmpty ? '' : words.first;
}

String _firstLetter(String word) =>
    String.fromCharCode(word.runes.first).toUpperCase();

/// Up to two capital letters: the first letter of the first and last words.
/// Returns "?" when there is no name.
String initialsOf(String name) {
  final words = _words(name);
  if (words.isEmpty) return '?';
  if (words.length == 1) return _firstLetter(words.first);
  return _firstLetter(words.first) + _firstLetter(words.last);
}