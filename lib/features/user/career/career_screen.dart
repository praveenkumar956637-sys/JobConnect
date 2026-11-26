import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import 'interview_home_screen.dart';
import 'my_skills_screen.dart';
import 'roadmap_list_screen.dart';

class CareerScreen extends StatelessWidget {
  const CareerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget screen) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => screen),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Career')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Tile(
              icon: Icons.psychology_outlined,
              title: 'My skills',
              subtitle: 'See how well you match each job',
              onTap: () => open(const MySkillsScreen()),
            ),
            const SizedBox(height: 12),
            _Tile(
              icon: Icons.route_outlined,
              title: 'Career roadmaps',
              subtitle: 'Step-by-step paths with progress you can tick off',
              onTap: () => open(const RoadmapListScreen()),
            ),
            const SizedBox(height: 12),
            _Tile(
              icon: Icons.quiz_outlined,
              title: 'Interview practice',
              subtitle: 'Offline questions with scores and explanations',
              onTap: () => open(const InterviewHomeScreen()),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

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
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}