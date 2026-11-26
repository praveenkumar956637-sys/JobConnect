import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/core/utils/profile_text.dart';
import 'package:jobconnect/models/user_profile.dart';

void main() {
  group('greetingFor', () {
    test('changes at noon and at 5 pm', () {
      expect(greetingFor(DateTime(2026, 1, 1, 0)), 'Good morning');
      expect(greetingFor(DateTime(2026, 1, 1, 11, 59)), 'Good morning');
      expect(greetingFor(DateTime(2026, 1, 1, 12)), 'Good afternoon');
      expect(greetingFor(DateTime(2026, 1, 1, 16, 59)), 'Good afternoon');
      expect(greetingFor(DateTime(2026, 1, 1, 17)), 'Good evening');
      expect(greetingFor(DateTime(2026, 1, 1, 23, 59)), 'Good evening');
    });
  });

  group('names', () {
    test('firstNameOf', () {
      expect(firstNameOf('Praveen Kumar M'), 'Praveen');
      expect(firstNameOf('  Asha  '), 'Asha');
      expect(firstNameOf(''), '');
      expect(firstNameOf('   '), '');
    });
    test('initialsOf uses the first and last words', () {
      expect(initialsOf('Praveen Kumar M'), 'PM');
      expect(initialsOf('praveen kumar'), 'PK');
      expect(initialsOf('Asha'), 'A');
      expect(initialsOf(''), '?');
      expect(initialsOf('   '), '?');
    });
  });

  group('UserProfile.fromMap', () {
    test('reads a complete document', () {
      final when = DateTime.utc(2026, 11, 1, 10);
      final profile = UserProfile.fromMap('u1', {
        'name': '  Asha Kumar ',
        'email': 'asha@example.com',
        'phone': '98765',
        'photoUrl': 'https://example.com/a.png',
        'designation': 'Flutter Developer',
        'careerObjective': 'Build apps',
        'skills': ['Flutter', ' Dart ', '', 5],
        'experienceLevel': 'fresher',
        'education': [
          {'degree': 'BSc', 'college': 'SKASC', 'year': '2026'},
          'not a map',
        ],
        'experience': [
          {'title': 'Intern', 'company': 'Acme', 'duration': '3 months'},
        ],
        'resumeUrl': 'https://example.com/cv.pdf',
        'createdAt': Timestamp.fromDate(when),
        'updatedAt': Timestamp.fromDate(when),
      });
      expect(profile.name, 'Asha Kumar');
      expect(profile.firstName, 'Asha');
      expect(profile.initials, 'AK');
      expect(profile.hasName, true);
      expect(profile.skills, ['Flutter', 'Dart']);
      expect(profile.experienceLevel, ExperienceLevel.fresher);
      expect(profile.education.length, 1);
      expect(profile.education.single.college, 'SKASC');
      expect(profile.experience.single.duration, '3 months');
      expect(profile.experience.single.description, '');
      expect(profile.createdAt!.toUtc(), when);
    });

    test('survives missing and wrong-typed fields', () {
      final profile = UserProfile.fromMap('u2', {
        'name': 42,
        'skills': 'Flutter',
        'education': {'a': 1},
        'experienceLevel': 'wizard',
        'createdAt': 'yesterday',
      });
      expect(profile.hasName, false);
      expect(profile.initials, '?');
      expect(profile.skills, isEmpty);
      expect(profile.education, isEmpty);
      expect(profile.experienceLevel, isNull);
      expect(profile.createdAt, isNull);
      expect(UserProfile.fromMap('u3', null).email, '');
    });

    test('entries round trip through toMap', () {
      const education = EducationEntry(degree: 'BSc', college: 'X', year: '2026');
      const experience = ExperienceEntry(
          title: 'Dev', company: 'Y', duration: '1 year', description: 'Did things');
      expect(EducationEntry.fromMap(education.toMap()).year, '2026');
      expect(ExperienceEntry.fromMap(experience.toMap()).description, 'Did things');
    });
  });
}