import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../models/user_profile.dart';

enum DrawerDestination {
  profile,
  resume,
  notifications,
  saved,
  applications,
  feedback,
  help,
  about,
  settings,
  logout,
}

const _items = <(DrawerDestination, IconData, String)>[
  (DrawerDestination.profile, Icons.person_outline, 'My Profile'),
  (DrawerDestination.resume, Icons.description_outlined, 'My Resume'),
  (DrawerDestination.notifications, Icons.notifications_none, 'Notifications'),
  (DrawerDestination.saved, Icons.favorite_border, 'Saved Jobs'),
  (DrawerDestination.applications, Icons.assignment_outlined, 'My Applications'),
  (DrawerDestination.feedback, Icons.rate_review_outlined, 'Feedback'),
  (DrawerDestination.help, Icons.help_outline, 'Help & Support'),
  (DrawerDestination.about, Icons.info_outline, 'About JobConnect'),
  (DrawerDestination.settings, Icons.settings_outlined, 'Settings'),
];

/// The navigation drawer opened by the hamburger icon on the Home page.
class UserDrawer extends StatelessWidget {
  const UserDrawer({
    super.key,
    required this.profile,
    required this.email,
    required this.selected,
    required this.onSelect,
  });

  final UserProfile? profile;
  final String email;
  final DrawerDestination? selected;
  final void Function(DrawerDestination destination) onSelect;

  @override
  Widget build(BuildContext context) {
    final name = profile?.name ?? '';
    final hasName = name.trim().isNotEmpty;

    return Drawer(
      backgroundColor: AppColors.white,
      child: Column(
        children: [
          InkWell(
            onTap: () => onSelect(DrawerDestination.profile),
            child: Container(
              width: double.infinity,
              color: AppColors.navy,
              padding: EdgeInsets.fromLTRB(
                16,
                MediaQuery.of(context).padding.top + 20,
                8,
                20,
              ),
              child: Row(
                children: [
                  UserAvatar(
                    name: name,
                    photoUrl: profile?.photoUrl,
                    radius: 30,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasName ? name : 'Complete your profile',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.border),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Welcome to JobConnect',
                          style: TextStyle(color: AppColors.border, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.white),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                for (final (destination, icon, label) in _items)
                  ListTile(
                    leading: Icon(
                      icon,
                      color: selected == destination
                          ? AppColors.royalBlue
                          : AppColors.secondaryText,
                    ),
                    title: Text(
                      label,
                      style: TextStyle(
                        fontWeight: selected == destination
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    selected: selected == destination,
                    selectedTileColor: AppColors.royalBlueTint,
                    selectedColor: AppColors.royalBlue,
                    onTap: () => onSelect(destination),
                  ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.logout, color: AppColors.error),
                  title: const Text(
                    'Logout',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => onSelect(DrawerDestination.logout),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}