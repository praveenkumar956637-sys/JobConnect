import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/profile_text.dart';

enum ExperienceLevel {
  fresher('fresher', 'Fresher'),
  experienced('experienced', 'Experienced');

  const ExperienceLevel(this.value, this.label);

  /// The text stored in Firestore.
  final String value;
  final String label;

  static ExperienceLevel? fromValue(Object? value) {
    for (final level in ExperienceLevel.values) {
      if (level.value == value) return level;
    }
    return null;
  }
}

String _text(Object? value) => value is String ? value.trim() : '';

class EducationEntry {
  const EducationEntry({
    required this.degree,
    required this.college,
    this.year = '',
  });

  final String degree;
  final String college;

  /// Graduation year, kept as text so "2026" or "Pursuing" both work.
  final String year;

  factory EducationEntry.fromMap(Map<dynamic, dynamic> map) => EducationEntry(
        degree: _text(map['degree']),
        college: _text(map['college']),
        year: _text(map['year']),
      );

  Map<String, Object> toMap() =>
      {'degree': degree, 'college': college, 'year': year};
}

class ExperienceEntry {
  const ExperienceEntry({
    required this.title,
    required this.company,
    this.duration = '',
    this.description = '',
  });

  final String title;
  final String company;
  final String duration;
  final String description;

  factory ExperienceEntry.fromMap(Map<dynamic, dynamic> map) => ExperienceEntry(
        title: _text(map['title']),
        company: _text(map['company']),
        duration: _text(map['duration']),
        description: _text(map['description']),
      );

  Map<String, Object> toMap() => {
        'title': title,
        'company': company,
        'duration': duration,
        'description': description,
      };
}

/// A person's profile, stored at users/{uid}.
class UserProfile {
  const UserProfile({
    required this.id,
    this.name = '',
    this.email = '',
    this.phone = '',
    this.photoUrl = '',
    this.designation = '',
    this.careerObjective = '',
    this.skills = const <String>[],
    this.experienceLevel,
    this.education = const <EducationEntry>[],
    this.experience = const <ExperienceEntry>[],
    this.resumeUrl = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final String photoUrl;
  final String designation;
  final String careerObjective;
  final List<String> skills;
  final ExperienceLevel? experienceLevel;
  final List<EducationEntry> education;
  final List<ExperienceEntry> experience;
  final String resumeUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get hasName => name.trim().isNotEmpty;
  String get firstName => firstNameOf(name);
  String get initials => initialsOf(name);

  /// Safe parsing: missing or wrong-typed fields never crash the app.
  factory UserProfile.fromMap(String id, Map<String, dynamic>? data) {
    final map = data ?? const <String, dynamic>{};
    final rawSkills = map['skills'];
    final rawEducation = map['education'];
    final rawExperience = map['experience'];
    final created = map['createdAt'];
    final updated = map['updatedAt'];

    return UserProfile(
      id: id,
      name: _text(map['name']),
      email: _text(map['email']),
      phone: _text(map['phone']),
      photoUrl: _text(map['photoUrl']),
      designation: _text(map['designation']),
      careerObjective: _text(map['careerObjective']),
      skills: rawSkills is List
          ? [
              for (final skill in rawSkills)
                if (skill is String && skill.trim().isNotEmpty) skill.trim(),
            ]
          : const <String>[],
      experienceLevel: ExperienceLevel.fromValue(map['experienceLevel']),
      education: rawEducation is List
          ? [
              for (final item in rawEducation)
                if (item is Map) EducationEntry.fromMap(item),
            ]
          : const <EducationEntry>[],
      experience: rawExperience is List
          ? [
              for (final item in rawExperience)
                if (item is Map) ExperienceEntry.fromMap(item),
            ]
          : const <ExperienceEntry>[],
      resumeUrl: _text(map['resumeUrl']),
      createdAt: created is Timestamp ? created.toDate() : null,
      updatedAt: updated is Timestamp ? updated.toDate() : null,
    );
  }
}