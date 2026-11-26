import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../models/user_profile.dart';
import '../../../services/profile_providers.dart';
import 'edit_profile_screen.dart';
import 'resume_logic.dart';

class ResumeScreen extends ConsumerWidget {
  const ResumeScreen({super.key, required this.email});

  final String email;

  void _edit(BuildContext context, UserProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EditProfileScreen(profile: profile, email: email),
      ),
    );
  }

  Future<void> _copy(BuildContext context, String text, String message) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(userProfileProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My Resume')),
      body: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(friendlyError(error), textAlign: TextAlign.center),
            ),
          ),
          data: (loaded) {
            final profile = loaded ?? UserProfile(id: '', email: email);
            return _body(context, profile);
          },
        ),
      ),
    );
  }

  Widget _body(BuildContext context, UserProfile profile) {
    final completeness = profileCompleteness(profile);
    final shownEmail = profile.email.isNotEmpty ? profile.email : email;
    final contact =
        [shownEmail, profile.phone].where((s) => s.isNotEmpty).join('  |  ');

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 6),
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.royalBlue,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Profile completeness',
                        style:
                            TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                  Text('${completeness.percent}%',
                      style: const TextStyle(
                          color: AppColors.royalBlue,
                          fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: completeness.percent / 100,
                  minHeight: 8,
                  backgroundColor: AppColors.border,
                  color: completeness.percent >= 75
                      ? AppColors.success
                      : AppColors.royalBlue,
                ),
              ),
              if (completeness.missing.isNotEmpty) ...[
                const SizedBox(height: 12),
                for (final item in completeness.missing)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.radio_button_unchecked,
                            size: 16, color: AppColors.secondaryText),
                        const SizedBox(width: 8),
                        Expanded(child: Text(item)),
                      ],
                    ),
                  ),
              ] else ...[
                const SizedBox(height: 12),
                const Text('Your profile is complete.',
                    style: TextStyle(color: AppColors.success)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x0F142B4A), blurRadius: 8, offset: Offset(0, 2)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.hasName ? profile.name : 'Your name',
                style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 22,
                    fontWeight: FontWeight.w800),
              ),
              if (profile.designation.isNotEmpty)
                Text(profile.designation,
                    style: const TextStyle(color: AppColors.secondaryText)),
              if (contact.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(contact,
                    style: const TextStyle(color: AppColors.secondaryText)),
              ],
              if (profile.careerObjective.isNotEmpty) ...[
                heading('OBJECTIVE'),
                Text(profile.careerObjective),
              ],
              if (profile.skills.isNotEmpty) ...[
                heading('SKILLS'),
                Text(profile.skills.join(', ')),
              ],
              if (profile.education.isNotEmpty) ...[
                heading('EDUCATION'),
                for (final e in profile.education)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                        '${e.degree}, ${e.college}${e.year.isEmpty ? '' : ' (${e.year})'}'),
                  ),
              ],
              if (profile.experienceLevel != null ||
                  profile.experience.isNotEmpty) ...[
                heading('EXPERIENCE'),
                if (profile.experienceLevel != null)
                  Text(profile.experienceLevel!.label,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                for (final e in profile.experience)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            '${e.title} at ${e.company}${e.duration.isEmpty ? '' : ' (${e.duration})'}',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        if (e.description.isNotEmpty) Text(e.description),
                      ],
                    ),
                  ),
              ],
              if (completeness.percent == 0)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: Text(
                    'Your resume is empty. Add your details in Edit Profile and they appear here.',
                    style: TextStyle(color: AppColors.secondaryText),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Resume file',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              if (profile.resumeUrl.isEmpty)
                const Text(
                  'No resume link added. JobConnect does not upload files: paste a link to your PDF (for example from Google Drive) in Edit Profile.',
                  style: TextStyle(color: AppColors.secondaryText),
                )
              else ...[
                SelectableText(profile.resumeUrl,
                    style: const TextStyle(color: AppColors.royalBlue)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _copy(context, profile.resumeUrl,
                      'Resume link copied. Paste it in a browser to open it.'),
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy link'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: completeness.percent == 0
                    ? null
                    : () => _copy(
                          context,
                          buildResumeText(profile, fallbackEmail: email),
                          'Resume copied as text',
                        ),
                icon: const Icon(Icons.copy_all),
                label: const Text('Copy as text'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _edit(context, profile),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit profile'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}