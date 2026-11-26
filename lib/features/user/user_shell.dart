import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../services/profile_providers.dart';
import 'applications/applications_screen.dart';
import 'career/career_screen.dart';
import 'common/user_drawer.dart';
import 'home/home_screen.dart';
import 'jobs/explore_screen.dart';
import 'notifications/notifications_screen.dart';
import 'profile/edit_profile_screen.dart';
import 'profile/profile_screen.dart';
import 'profile/resume_screen.dart';
import 'saved/saved_jobs_screen.dart';
import 'support/about_screen.dart';
import 'support/feedback_screen.dart';
import 'support/help_screen.dart';
import 'support/settings_screen.dart';

/// The signed-in User's app: five tabs, a bottom bar and a side drawer.
class UserShell extends ConsumerStatefulWidget {
  const UserShell({super.key, required this.email, required this.onSignOut});

  final String email;
  final VoidCallback onSignOut;

  @override
  ConsumerState<UserShell> createState() => _UserShellState();
}

class _UserShellState extends ConsumerState<UserShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _ensureProfile();
  }

  /// Accounts made before profiles existed get a profile record on first use.
  Future<void> _ensureProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await ref.read(profileRepositoryProvider).ensureExists(
            uid: user.uid,
            email: user.email ?? widget.email,
            displayName: user.displayName,
          );
    } catch (_) {
      // The app still works without a profile record; try again next launch.
      return;
    }
  }

  void _openProfileOrEdit() {
    final profile = ref.read(userProfileProvider).value;
    if (profile == null) {
      _goTab(4);
      return;
    }
    _push(EditProfileScreen(profile: profile, email: widget.email));
  }

  void _goTab(int index) => setState(() => _index = index);

  void _push(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again to use JobConnect.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) widget.onSignOut();
  }

  void _openNotifications() {
    _push(const NotificationsScreen());
  }

  void _onDrawerSelect(DrawerDestination destination) {
    _scaffoldKey.currentState?.closeDrawer();
    switch (destination) {
      case DrawerDestination.profile:
        _goTab(4);
      case DrawerDestination.applications:
        _goTab(2);
      case DrawerDestination.saved:
        _push(const SavedJobsScreen());
      case DrawerDestination.resume:
        _push(ResumeScreen(email: widget.email));
      case DrawerDestination.notifications:
        _openNotifications();
      case DrawerDestination.feedback:
        _push(FeedbackScreen(email: widget.email));
      case DrawerDestination.help:
        _push(
          HelpScreen(
            onOpenFeedback: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => FeedbackScreen(email: widget.email),
              ),
            ),
          ),
        );
      case DrawerDestination.about:
        _push(const AboutScreen());
      case DrawerDestination.settings:
        _push(SettingsScreen(email: widget.email, onLogout: _confirmLogout));
      case DrawerDestination.logout:
        _confirmLogout();
    }
  }

  DrawerDestination? get _selectedDestination {
    switch (_index) {
      case 2:
        return DrawerDestination.applications;
      case 4:
        return DrawerDestination.profile;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).value;

    return Scaffold(
      key: _scaffoldKey,
      drawer: UserDrawer(
        profile: profile,
        email: widget.email,
        selected: _selectedDestination,
        onSelect: _onDrawerSelect,
      ),
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            onMenu: () => _scaffoldKey.currentState?.openDrawer(),
            onOpenNotifications: _openNotifications,
            onBrowse: () => _goTab(1),
            onOpenApplications: () => _goTab(2),
            onOpenProfile: _openProfileOrEdit,
          ),
          const ExploreScreen(),
          const ApplicationsScreen(),
          const CareerScreen(),
          ProfileScreen(email: widget.email, onSignOut: _confirmLogout),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppColors.white,
        selectedIndex: _index,
        onDestinationSelected: _goTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            selectedIcon: Icon(Icons.manage_search),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Applications',
          ),
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: 'Career',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}