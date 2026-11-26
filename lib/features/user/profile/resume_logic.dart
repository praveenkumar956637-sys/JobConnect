import '../../../models/user_profile.dart';

/// Plain-text version of the profile, for copying into other places.
String buildResumeText(UserProfile profile, {String fallbackEmail = ''}) {
  final lines = <String>[];
  final email = profile.email.isNotEmpty ? profile.email : fallbackEmail;

  if (profile.hasName) lines.add(profile.name);
  if (profile.designation.isNotEmpty) lines.add(profile.designation);
  final contact = [email, profile.phone].where((s) => s.isNotEmpty).join(' | ');
  if (contact.isNotEmpty) lines.add(contact);

  void section(String title, List<String> body) {
    if (body.isEmpty) return;
    if (lines.isNotEmpty) lines.add('');
    lines.add(title);
    lines.addAll(body);
  }

  section('OBJECTIVE',
      profile.careerObjective.isEmpty ? [] : [profile.careerObjective]);
  section('SKILLS', profile.skills.isEmpty ? [] : [profile.skills.join(', ')]);
  section('EDUCATION', [
    for (final e in profile.education)
      '- ${e.degree}, ${e.college}${e.year.isEmpty ? '' : ' (${e.year})'}',
  ]);
  section('EXPERIENCE', [
    if (profile.experienceLevel != null) profile.experienceLevel!.label,
    for (final e in profile.experience) ...[
      '- ${e.title} at ${e.company}${e.duration.isEmpty ? '' : ' (${e.duration})'}',
      if (e.description.isNotEmpty) '  ${e.description}',
    ],
  ]);
  section('RESUME LINK', profile.resumeUrl.isEmpty ? [] : [profile.resumeUrl]);

  return lines.join('\n');
}

class ProfileCompleteness {
  const ProfileCompleteness({required this.percent, required this.missing});

  final int percent;
  final List<String> missing;
}

/// How much of the profile is filled in, and what is still missing.
ProfileCompleteness profileCompleteness(UserProfile profile) {
  final checks = <(String, bool)>[
    ('Add your full name', profile.hasName),
    ('Add a phone number', profile.phone.isNotEmpty),
    ('Add a designation', profile.designation.isNotEmpty),
    ('Write a career objective', profile.careerObjective.isNotEmpty),
    ('Add your skills', profile.skills.isNotEmpty),
    ('Add your education', profile.education.isNotEmpty),
    ('Say if you are a fresher or experienced', profile.experienceLevel != null),
    ('Add a resume link', profile.resumeUrl.isNotEmpty),
  ];
  final done = checks.where((c) => c.$2).length;
  return ProfileCompleteness(
    percent: (done * 100 / checks.length).round(),
    missing: [
      for (final c in checks)
        if (!c.$2) c.$1,
    ],
  );
}