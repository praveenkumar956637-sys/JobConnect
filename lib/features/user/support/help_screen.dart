import 'package:flutter/material.dart';

import '../../../app/theme.dart';

class _Faq {
  const _Faq(this.question, this.answer);

  final String question;
  final String answer;
}

class _FaqGroup {
  const _FaqGroup(this.title, this.icon, this.items);

  final String title;
  final IconData icon;
  final List<_Faq> items;
}

const _groups = <_FaqGroup>[
  _FaqGroup('Login help', Icons.lock_outline, [
    _Faq('I forgot my password',
        'On the sign-in screen, type your email and tap "Forgot password?". A reset link is emailed to you. Check your spam folder if it does not arrive.'),
    _Faq('It says incorrect email or password',
        'Check the email for typing mistakes and that Caps Lock is off. If you are still stuck, use "Forgot password?" to set a new one.'),
    _Faq('Can I change my email address?',
        'Not inside the app yet. Your sign-in email is shown on your profile but cannot be edited.'),
  ]),
  _FaqGroup('Applications', Icons.assignment_outlined, [
    _Faq('How do I apply for a job?',
        'Open a job from Home or Explore, then tap Apply. You can add a short note. Your application then shows under the Applications tab.'),
    _Faq('What do the application statuses mean?',
        'Applied means your application was sent. Later steps, such as Shortlisted, Offered or Rejected, are set by the JobConnect admin team and appear in your Applications tab.'),
    _Faq('Can I withdraw an application?',
        'Not yet. Applications cannot be withdrawn from the app.'),
    _Faq('A job looks fake or misleading',
        'Open the job, tap the menu at the top right and choose Report. The admin team reviews reports.'),
  ]),
  _FaqGroup('Profile and resume', Icons.person_outline, [
    _Faq('How do I add my name, skills and education?',
        'Open the Profile tab and tap Edit Profile. Save your changes and they appear on your profile and Home page.'),
    _Faq('How do I add a profile photo?',
        'Photos are not uploaded. In Edit Profile, paste a link to an image that starts with https://. Without a photo, your initials are shown.'),
    _Faq('How do I add my resume?',
        'Files are not uploaded to JobConnect. Put your PDF on a service such as Google Drive, make sure anyone with the link can view it, and paste that link in Edit Profile under Resume.'),
    _Faq('Where can I see my resume?',
        'Open My Resume from the menu. It is built from your profile and shows what is still missing.'),
  ]),
  _FaqGroup('Jobs and skills', Icons.work_outline, [
    _Faq('How is the skill match worked out?',
        'Your skills are compared with the skills a job asks for. 75% or more is a strong match, 40–74% partial, and below 40% low.'),
    _Faq('Why is Recommended for you empty?',
        'Recommendations need skills. Add them in Edit Profile or in Career > My Skills.'),
    _Faq('How do I save a job?',
        'Tap the heart on a job. Find saved jobs in the menu under Saved Jobs.'),
  ]),
];

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key, required this.onOpenFeedback});

  final VoidCallback onOpenFeedback;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final group in _groups) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8, top: 4),
                child: Row(
                  children: [
                    Icon(group.icon, size: 20, color: AppColors.royalBlue),
                    const SizedBox(width: 8),
                    Text(group.title,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                  border: Border.all(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final faq in group.items)
                      ExpansionTile(
                        shape: const Border(),
                        collapsedShape: const Border(),
                        title: Text(faq.question,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w600)),
                        childrenPadding:
                            const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(faq.answer,
                              style: const TextStyle(
                                  color: AppColors.secondaryText)),
                        ],
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.royalBlueTint,
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Contact support',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text(
                    'Still stuck? Send a message with the Feedback form. It goes straight to the JobConnect team.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: onOpenFeedback,
                    icon: const Icon(Icons.rate_review_outlined),
                    label: const Text('Send feedback'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}