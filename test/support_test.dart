import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/features/user/profile/resume_logic.dart';
import 'package:jobconnect/features/user/support/support_logic.dart';
import 'package:jobconnect/models/user_profile.dart';

void main() {
  group('feedback', () {
    test('message validation', () {
      expect(validateFeedbackMessage(null), isNotNull);
      expect(validateFeedbackMessage('   '), isNotNull);
      expect(validateFeedbackMessage('too short'), isNotNull);
      expect(validateFeedbackMessage('This is long enough.'), isNull);
      expect(validateFeedbackMessage('x' * (feedbackMaxLength + 1)), isNotNull);
    });

    test('categories match the values the Firestore rules allow', () {
      expect(
        FeedbackCategory.values.map((c) => c.value).toSet(),
        {'bug', 'suggestion', 'job_posting', 'account', 'other'},
      );
    });
  });

  group('resume', () {
    const full = UserProfile(
      id: 'u',
      name: 'Asha Kumar',
      email: 'asha@example.com',
      phone: '98765',
      designation: 'Flutter Developer',
      careerObjective: 'Build apps',
      skills: ['Flutter', 'Dart'],
      experienceLevel: ExperienceLevel.fresher,
      education: [EducationEntry(degree: 'BSc', college: 'SKASC', year: '2026')],
      experience: [
        ExperienceEntry(
          title: 'Intern',
          company: 'Acme',
          duration: '3 months',
          description: 'Built UI',
        ),
      ],
      resumeUrl: 'https://example.com/cv.pdf',
    );

    test('resume text contains each section', () {
      final text = buildResumeText(full);
      expect(text, contains('Asha Kumar'));
      expect(text, contains('asha@example.com | 98765'));
      expect(text, contains('SKILLS\nFlutter, Dart'));
      expect(text, contains('- BSc, SKASC (2026)'));
      expect(text, contains('- Intern at Acme (3 months)'));
      expect(text, contains('  Built UI'));
      expect(text, contains('https://example.com/cv.pdf'));
    });

    test('an empty profile gives no empty sections', () {
      final text = buildResumeText(const UserProfile(id: '', email: ''));
      expect(text, isEmpty);
      final withEmail = buildResumeText(
        const UserProfile(id: '', email: ''),
        fallbackEmail: 'me@example.com',
      );
      expect(withEmail, 'me@example.com');
      expect(withEmail, isNot(contains('SKILLS')));
    });

    test('completeness', () {
      final complete = profileCompleteness(full);
      expect(complete.percent, 100);
      expect(complete.missing, isEmpty);

      final empty = profileCompleteness(const UserProfile(id: '', email: ''));
      expect(empty.percent, 0);
      expect(empty.missing.length, 8);

      final partial = profileCompleteness(
        const UserProfile(id: 'u', name: 'Asha', email: 'a@b.c', skills: ['Dart']),
      );
      expect(partial.percent, 25);
      expect(partial.missing, isNot(contains('Add your full name')));
      expect(partial.missing, contains('Add a phone number'));
    });
  });
}