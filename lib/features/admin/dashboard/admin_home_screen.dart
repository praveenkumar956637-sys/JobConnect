import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../models/admin_stats.dart';
import '../../../models/application.dart';
import '../../../services/admin_feedback_providers.dart';
import '../../../services/admin_providers.dart';
import '../../user/applications/applications_screen.dart' show statusColor;
import '../applications/admin_applications_screen.dart';
import '../common/confirm_logout.dart';
import '../companies/company_list_screen.dart';
import '../demo/demo_data_screen.dart';
import '../feedback/admin_feedback_screen.dart';
import '../jobs/job_list_screen.dart';
import '../moderation/admin_reports_screen.dart';
import '../moderation/admin_verification_screen.dart';
import '../profile/admin_profile_screen.dart';
import '../settings/admin_settings_screen.dart';

class AdminHomeScreen extends ConsumerWidget {
  const AdminHomeScreen({
    super.key,
    required this.email,
    required this.onSignOut,
  });

  final String email;
  final VoidCallback onSignOut;

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  void _refresh(WidgetRef ref) {
    ref.invalidate(adminStatsProvider);
    ref.invalidate(newFeedbackCountProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminStatsProvider);
    final newFeedback = ref.watch(newFeedbackCountProvider).value ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandLogo(height: 28, onDark: true),
            SizedBox(width: 8),
            Text('Admin'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh numbers',
            icon: const Icon(Icons.refresh),
            onPressed: () => _refresh(ref),
          ),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => confirmAdminLogout(context, onSignOut),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            _refresh(ref);
            await ref.read(adminStatsProvider.future).then((_) {}, onError: (_) {});
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _AdminHeader(email: email),
              const SizedBox(height: 16),
              stats.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, stackTrace) => Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Text(friendlyError(error), textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () => ref.invalidate(adminStatsProvider),
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
                data: (data) => _StatsSection(stats: data),
              ),
              const SizedBox(height: 24),
              const Text('Manage',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              _AdminTile(
                icon: Icons.assignment_outlined,
                title: 'Applications',
                subtitle: 'Review applicants and change their status',
                onTap: () => _open(context, const AdminApplicationsScreen()),
              ),
              const SizedBox(height: 12),
              _AdminTile(
                icon: Icons.rate_review_outlined,
                title: 'Feedback',
                subtitle: 'Messages from users',
                badge: newFeedback,
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const AdminFeedbackScreen()),
                  );
                  ref.invalidate(newFeedbackCountProvider);
                },
              ),
              const SizedBox(height: 12),
              _AdminTile(
                icon: Icons.flag_outlined,
                title: 'Job reports',
                subtitle: 'Review reports about suspicious jobs',
                onTap: () => _open(context, const AdminReportsScreen()),
              ),
              const SizedBox(height: 12),
              _AdminTile(
                icon: Icons.verified_outlined,
                title: 'Company verification',
                subtitle: 'Mark companies as verified or rejected',
                onTap: () => _open(context, const AdminVerificationScreen()),
              ),
              const SizedBox(height: 12),
              _AdminTile(
                icon: Icons.business_outlined,
                title: 'Companies',
                subtitle: 'Add, edit, publish and remove companies',
                onTap: () => _open(context, const CompanyListScreen()),
              ),
              const SizedBox(height: 12),
              _AdminTile(
                icon: Icons.work_outline,
                title: 'Jobs',
                subtitle: 'Add, edit, publish and close jobs',
                onTap: () => _open(context, const JobListScreen()),
              ),
              const SizedBox(height: 12),
              _AdminTile(
                icon: Icons.dataset_outlined,
                title: 'Demo data',
                subtitle: 'Add or remove the sample companies and jobs',
                onTap: () => _open(context, const DemoDataScreen()),
              ),
              const SizedBox(height: 24),
              const Text('Account',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              _AdminTile(
                icon: Icons.admin_panel_settings_outlined,
                title: 'Admin profile',
                subtitle: 'Your admin account details',
                onTap: () => _open(context, AdminProfileScreen(email: email)),
              ),
              const SizedBox(height: 12),
              _AdminTile(
                icon: Icons.settings_outlined,
                title: 'Settings',
                subtitle: 'Password, about and log out',
                onTap: () => _open(
                  context,
                  AdminSettingsScreen(email: email, onSignOut: onSignOut),
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => confirmAdminLogout(context, onSignOut),
                icon: const Icon(Icons.logout, color: AppColors.error),
                label: const Text('Log out',
                    style: TextStyle(color: AppColors.error)),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminHeader extends StatelessWidget {
  const _AdminHeader({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Color(0x33142B4A), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.royalBlue,
            child: Icon(Icons.admin_panel_settings, color: AppColors.white, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Administrator',
                    style: TextStyle(
                        color: AppColors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.border)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.royalBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text('ADMIN',
                style: TextStyle(
                    color: AppColors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1)),
          ),
        ],
      ),
    );
  }
}

class _StatsSection extends StatelessWidget {
  const _StatsSection({required this.stats});

  final AdminStats stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 116,
          ),
          children: [
            _StatCard(
              label: 'Companies',
              value: stats.companiesTotal,
              detail: '${stats.companiesPublished} published',
            ),
            _StatCard(
              label: 'Jobs',
              value: stats.jobsTotal,
              detail:
                  '${stats.jobsPublished} live · ${stats.jobsDraft} draft · ${stats.jobsClosed} closed',
            ),
            _StatCard(
              label: 'Applications',
              value: stats.applicationsTotal,
              detail: '${stats.inProgress} in progress',
            ),
            _StatCard(
              label: 'Reports to review',
              value: stats.reportsPending,
              detail: 'pending moderation',
            ),
            _StatCard(
              label: 'Verified companies',
              value: stats.companiesVerified,
              detail: '${stats.companiesPending} awaiting review',
            ),
            _StatCard(
              label: 'Offers made',
              value: stats.countFor(ApplicationStatus.offered),
              detail: '${stats.countFor(ApplicationStatus.rejected)} rejected',
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text('Applications by status',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: AppColors.border),
          ),
          child: stats.applicationsTotal == 0
              ? const Text('No applications yet.',
                  style: TextStyle(color: AppColors.secondaryText))
              : Column(
                  children: [
                    for (final status in ApplicationStatus.values)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 104,
                              child: Text(status.label,
                                  style: const TextStyle(fontSize: 13)),
                            ),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: stats.countFor(status) /
                                      stats.applicationsTotal,
                                  minHeight: 10,
                                  backgroundColor: AppColors.border,
                                  color: statusColor(status),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 36,
                              child: Text(
                                '${stats.countFor(status)}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.detail,
  });

  final String label;
  final int value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x0F142B4A), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.secondaryText, fontSize: 13)),
          Text('$value',
              style: const TextStyle(
                  color: AppColors.navy, fontSize: 26, fontWeight: FontWeight.w800)),
          Text(detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.secondaryText, fontSize: 12)),
        ],
      ),
    );
  }
}

class _AdminTile extends StatelessWidget {
  const _AdminTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.white,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.royalBlue),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: badge > 0
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.royalBlue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      badge > 99 ? '99+' : '$badge',
                      style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right),
                ],
              )
            : const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}