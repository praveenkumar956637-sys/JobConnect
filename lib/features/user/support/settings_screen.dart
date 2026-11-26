import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../models/user_profile.dart';
import '../../../services/auth_service.dart';
import '../../../services/profile_providers.dart';
import '../../../services/providers.dart';
import '../profile/edit_profile_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, required this.email, required this.onLogout});

  final String email;
  final VoidCallback onLogout;

  Future<void> _changePassword(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final auth = ref.read(authServiceProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change password'),
        content: Text('We will email a password reset link to $email.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Send link'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await auth.sendPasswordReset(email);
      messenger.showSnackBar(
        SnackBar(content: Text('If an account exists, a reset link was sent to $email.')),
      );
    } on AuthFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(error))));
    }
  }

  Widget _tile(IconData icon, String title, String subtitle, VoidCallback onTap,
      {Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? AppColors.royalBlue),
      title: Text(title,
          style: TextStyle(fontWeight: FontWeight.w700, color: color)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppTheme.radius),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  UserAvatar(
                      name: profile?.name ?? '',
                      photoUrl: profile?.photoUrl,
                      radius: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (profile?.hasName ?? false) ? profile!.name : 'No name yet',
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        Text(email,
                            style: const TextStyle(color: AppColors.secondaryText)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppTheme.radius),
                border: Border.all(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _tile(
                    Icons.edit_outlined,
                    'Edit profile',
                    'Name, skills, education and more',
                    () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => EditProfileScreen(
                          profile: profile ?? UserProfile(id: '', email: email),
                          email: email,
                        ),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  _tile(
                    Icons.lock_reset,
                    'Change password',
                    'Email me a password reset link',
                    () => _changePassword(context, ref),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.royalBlueTint,
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
              child: const Text(
                'Your skills and roadmap progress are also kept on this device, so they stay when you sign out.',
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout),
              label: const Text('Log out'),
            ),
          ],
        ),
      ),
    );
  }
}