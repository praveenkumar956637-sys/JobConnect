import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Widget _block(String title, String body) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(body, style: const TextStyle(color: AppColors.secondaryText)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About JobConnect')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(
                  color: AppColors.royalBlue,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.work_outline,
                    size: 36, color: AppColors.white),
              ),
            ),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                AppConstants.appName,
                style: TextStyle(
                    color: AppColors.navy,
                    fontSize: 24,
                    fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 4),
            const Center(
              child: Text(
                AppConstants.tagline,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.secondaryText),
              ),
            ),
            const SizedBox(height: 24),
            _block('What it does',
                'JobConnect helps you find jobs, apply and follow your applications. You can also build your profile, match your skills to jobs, follow career roadmaps and practise interview questions.'),
            _block('Your data',
                'Your name, email, profile details and applications are stored in your JobConnect account on Firebase. Your skills and roadmap progress are also kept on this device. Photos and resumes are not uploaded: only the links you paste are stored.'),
            _block('Built with', 'Flutter and Firebase.'),
          ],
        ),
      ),
    );
  }
}