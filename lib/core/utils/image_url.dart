// Helpers for profile photo links, including Google Drive sharing links.

const _driveHosts = {
  'drive.google.com',
  'docs.google.com',
  'drive.usercontent.google.com',
};

/// Drive file ids are letters, digits, "_" and "-". Anything else is refused,
/// so nothing unexpected can end up inside a URL we build.
final _idPattern = RegExp(r'^[A-Za-z0-9_-]{10,100}$');

bool isGoogleDriveLink(String raw) {
  final uri = Uri.tryParse(raw.trim());
  return uri != null && _driveHosts.contains(uri.host.toLowerCase());
}

/// The file id from a Google Drive link, or null when the link has none
/// (a folder, a Google document, a malformed link, or not a Drive link).
String? driveFileId(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null || !_driveHosts.contains(uri.host.toLowerCase())) return null;

  final segments = uri.pathSegments;
  if (segments.isEmpty || segments.contains('folders')) return null;

  String? candidate;
  if (segments.first == 'file') {
    // /file/d/<id>/view  and  /file/u/0/d/<id>/view
    final dIndex = segments.indexOf('d');
    if (dIndex != -1 && dIndex + 1 < segments.length) {
      candidate = segments[dIndex + 1];
    }
  } else if (const {'open', 'uc', 'thumbnail', 'download'}.contains(segments.first)) {
    candidate = uri.queryParameters['id'];
  }

  if (candidate == null || !_idPattern.hasMatch(candidate)) return null;
  return candidate;
}

/// A message when a Google Drive link can never be an image; null otherwise
/// (including for links that are not Drive links at all).
String? driveLinkProblem(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null || !_driveHosts.contains(uri.host.toLowerCase())) return null;

  final segments = uri.pathSegments;
  if (segments.contains('folders')) {
    return 'That is a Google Drive folder. Share a single image file instead.';
  }
  if (uri.host.toLowerCase() == 'docs.google.com' &&
      segments.isNotEmpty &&
      const {'document', 'spreadsheets', 'presentation', 'forms'}
          .contains(segments.first)) {
    return 'That is a Google document, not an image. Use the link of an image file.';
  }
  if (driveFileId(raw) == null) {
    return 'Could not find an image file in that Google Drive link. '
        'Copy the link of the image file itself.';
  }
  return null;
}

/// Form validator for the profile photo link. Empty is fine.
String? validatePhotoLink(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  if (text.length > 1000) return 'Link is too long';
  final uri = Uri.tryParse(text);
  final ok = uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.isNotEmpty;
  if (!ok) return 'Enter a full link starting with https://';
  return driveLinkProblem(text);
}

/// The URLs to try, in order, for showing this photo. Empty when the link is
/// empty or not usable. The saved link is never changed; only these display
/// URLs are built from it.
List<String> photoCandidates(String? raw) {
  final text = (raw ?? '').trim();
  if (text.isEmpty || validatePhotoLink(text) != null) return const <String>[];

  final id = driveFileId(text);
  if (id == null) return [text];

  return [
    'https://drive.google.com/thumbnail?id=$id&sz=w512',
    'https://drive.google.com/uc?export=view&id=$id',
    'https://lh3.googleusercontent.com/d/$id=w512',
  ];
}