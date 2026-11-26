import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../services/skills_providers.dart';
import '../../../services/user_providers.dart';
import '../../career/skill_match.dart';

const _suggestions = [
  'Flutter', 'Dart', 'Python', 'Java', 'JavaScript', 'HTML', 'CSS', 'SQL',
  'Firebase', 'Git', 'React', 'Communication', 'Excel', 'Figma',
];

class MySkillsScreen extends ConsumerStatefulWidget {
  const MySkillsScreen({super.key});

  @override
  ConsumerState<MySkillsScreen> createState() => _MySkillsScreenState();
}

class _MySkillsScreenState extends ConsumerState<MySkillsScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _persist(List<String> skills) async {
    final uid = ref.read(uidProvider);
    if (uid == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(skillsRepositoryProvider).save(uid, skills);
      ref.invalidate(mySkillsProvider);
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(friendlyError(error)),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _add(List<String> current, String input) async {
    final problem = validateNewSkill(current, input);
    if (problem != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(problem), backgroundColor: AppColors.error),
      );
      return;
    }
    _controller.clear();
    await _persist([...current, cleanSkill(input)]);
  }

  Future<void> _remove(List<String> current, String skill) {
    return _persist([
      for (final item in current)
        if (item != skill) item,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final skills = ref.watch(mySkillsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My skills')),
      body: SafeArea(
        child: skills.when(
          loading: () => const LoadingView(message: 'Loading your skills...'),
          error: (error, stackTrace) => ErrorState(
            message: friendlyError(error),
            onRetry: () => ref.invalidate(mySkillsProvider),
          ),
          data: (current) {
            final owned = current.map(normalizeSkillName).toSet();
            final available = [
              for (final s in _suggestions)
                if (!owned.contains(normalizeSkillName(s))) s,
            ];
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Add the skills you have. JobConnect compares them with each job\'s required skills. They are saved on this device only.',
                  style: TextStyle(color: AppColors.secondaryText),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        textCapitalization: TextCapitalization.words,
                        maxLength: maxSkillLength,
                        decoration: appInputDecoration(
                            label: 'Add a skill', icon: Icons.add),
                        onSubmitted: (value) => _add(current, value),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: FilledButton(
                        onPressed: () => _add(current, _controller.text),
                        child: const Text('Add'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Your skills (${current.length})',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (current.isEmpty)
                  const Text('No skills yet. Add one above or tap a suggestion.',
                      style: TextStyle(color: AppColors.secondaryText))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final skill in current)
                        InputChip(
                          label: Text(skill),
                          backgroundColor: AppColors.royalBlueTint,
                          side: BorderSide.none,
                          onDeleted: () => _remove(current, skill),
                        ),
                    ],
                  ),
                if (available.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Suggestions',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final skill in available)
                        ActionChip(
                          avatar: const Icon(Icons.add, size: 16),
                          label: Text(skill),
                          onPressed: () => _add(current, skill),
                        ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}