import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../models/user_profile.dart';
import '../../../services/profile_providers.dart';
import '../saved/saved_jobs_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, required this.email, required this.onSignOut});

  final String email;
  final VoidCallback onSignOut;

  void _edit(BuildContext context, UserProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EditProfileScreen(profile: profile, email: email),
      ),
    );
  }

  Future<void> _copyResume(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: url));
    messenger.showSnackBar(
      const SnackBar(content: Text('Resume link copied. Paste it in a browser to open it.')),
    );
  }

  Future<void> _removeResume(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove resume link?'),
        content: const Text(
            'The link is removed from your profile. Your file itself is not deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      await ref
          .read(profileRepositoryProvider)
          .update(uid: uid, email: email, fields: {'resumeUrl': null});
      messenger.showSnackBar(const SnackBar(content: Text('Resume link removed')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(error))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(userProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          if (async.hasValue)
            IconButton(
              tooltip: 'Edit profile',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _edit(
                context,
                async.value ?? UserProfile(id: '', email: email),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(friendlyError(error), textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => ref.invalidate(userProfileProvider),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
          data: (loaded) {
            final profile = loaded ?? UserProfile(id: '', email: email);
            return _buildBody(context, ref, profile);
          },
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, UserProfile profile) {
    final shownEmail = profile.email.isNotEmpty ? profile.email : email;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Section(
          child: Column(
            children: [
              UserAvatar(
                name: profile.name,
                photoUrl: profile.photoUrl,
                radius: 44,
              ),
              const SizedBox(height: 12),
              Text(
                profile.hasName ? profile.name : 'Add your name',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              if (profile.designation.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  profile.designation,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.secondaryText),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _edit(context, profile),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit Profile'),
              ),
            ],
          ),
        ),
        if (!profile.hasName) ...[
          const SizedBox(height: 12),
          _Section(
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: AppColors.royalBlue),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('Add your name and a few details so employers and the app can greet you properly.'),
                ),
                TextButton(
                  onPressed: () => _edit(context, profile),
                  child: const Text('Complete'),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        _Section(
          title: 'Contact',
          icon: Icons.contact_mail_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InfoRow(Icons.email_outlined, shownEmail),
              const SizedBox(height: 8),
              _InfoRow(
                Icons.phone_outlined,
                profile.phone.isEmpty ? 'Phone not added' : profile.phone,
                muted: profile.phone.isEmpty,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'Career objective',
          icon: Icons.flag_outlined,
          child: Text(
            profile.careerObjective.isEmpty
                ? 'Not added yet'
                : profile.careerObjective,
            style: TextStyle(
              color: profile.careerObjective.isEmpty
                  ? AppColors.secondaryText
                  : AppColors.darkText,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'Skills',
          icon: Icons.psychology_outlined,
          child: profile.skills.isEmpty
              ? const Text('No skills added yet',
                  style: TextStyle(color: AppColors.secondaryText))
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final skill in profile.skills)
                      Chip(
                        label: Text(skill),
                        backgroundColor: AppColors.royalBlueTint,
                        side: BorderSide.none,
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'Education',
          icon: Icons.school_outlined,
          child: profile.education.isEmpty
              ? const Text('No education added yet',
                  style: TextStyle(color: AppColors.secondaryText))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final item in profile.education)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.degree,
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(item.college),
                            if (item.year.isNotEmpty)
                              Text(item.year,
                                  style: const TextStyle(
                                      color: AppColors.secondaryText)),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'Experience',
          icon: Icons.work_outline,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.experienceLevel?.label ?? 'Level not specified',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if (profile.experience.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('No work experience added yet',
                      style: TextStyle(color: AppColors.secondaryText)),
                )
              else
                for (final item in profile.experience)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(item.company),
                        if (item.duration.isNotEmpty)
                          Text(item.duration,
                              style: const TextStyle(
                                  color: AppColors.secondaryText)),
                        if (item.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(item.description),
                        ],
                      ],
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'Resume',
          icon: Icons.description_outlined,
          child: profile.resumeUrl.isEmpty
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('No resume added',
                        style: TextStyle(color: AppColors.secondaryText)),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => _edit(context, profile),
                      icon: const Icon(Icons.add_link),
                      label: const Text('Add resume link'),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      profile.resumeUrl,
                      style: const TextStyle(color: AppColors.royalBlue),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _copyResume(context, profile.resumeUrl),
                          icon: const Icon(Icons.copy),
                          label: const Text('Copy link'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _edit(context, profile),
                          icon: const Icon(Icons.swap_horiz),
                          label: const Text('Replace'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _removeResume(context, ref),
                          icon: const Icon(Icons.delete_outline,
                              color: AppColors.error),
                          label: const Text('Remove',
                              style: TextStyle(color: AppColors.error)),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        _Section(
          padded: false,
          child: ListTile(
            leading: const Icon(Icons.favorite_border, color: AppColors.royalBlue),
            title: const Text('Saved jobs',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Jobs you saved for later'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SavedJobsScreen()),
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: onSignOut,
          icon: const Icon(Icons.logout),
          label: const Text('Log out'),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({this.title, this.icon, required this.child, this.padded = true});

  final String? title;
  final IconData? icon;
  final Widget child;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: AppColors.royalBlue),
                const SizedBox(width: 8),
              ],
              Text(title!,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 12),
        ],
        child,
      ],
    );

    return Container(
      width: double.infinity,
      padding: padded ? const EdgeInsets.all(16) : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x0F142B4A), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: content,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.text, {this.muted = false});

  final IconData icon;
  final String text;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.secondaryText),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: muted ? AppColors.secondaryText : AppColors.darkText,
            ),
          ),
        ),
      ],
    );
  }
}