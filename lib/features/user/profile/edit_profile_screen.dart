import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/image_url.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../models/user_profile.dart';
import '../../../services/profile_providers.dart';
import '../../../services/skills_providers.dart';
import 'entry_dialogs.dart';
import 'profile_form_logic.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key, required this.profile, required this.email});

  final UserProfile profile;
  final String email;

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.name);
  late final _phone = TextEditingController(text: widget.profile.phone);
  late final _designation =
      TextEditingController(text: widget.profile.designation);
  late final _objective =
      TextEditingController(text: widget.profile.careerObjective);
  late final _photo = TextEditingController(text: widget.profile.photoUrl);
  late final _resume = TextEditingController(text: widget.profile.resumeUrl);
  final _skillInput = TextEditingController();

  late List<String> _skills = [...widget.profile.skills];
  late List<EducationEntry> _education = [...widget.profile.education];
  late List<ExperienceEntry> _experience = [...widget.profile.experience];
  late ExperienceLevel? _level = widget.profile.experienceLevel;
  bool _saving = false;
  String? _failedPhoto;

  void _markPhotoFailed(String text) {
    if (mounted && _failedPhoto != text) setState(() => _failedPhoto = text);
  }

  @override
  void initState() {
    super.initState();
    _name.addListener(_refresh);
    _photo.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _designation.dispose();
    _objective.dispose();
    _photo.dispose();
    _resume.dispose();
    _skillInput.dispose();
    super.dispose();
  }

  void _addSkillFromInput() {
    final updated = addSkills(_skills, _skillInput.text);
    setState(() {
      _skills = updated;
      _skillInput.clear();
    });
  }

  Future<void> _addEducation() async {
    final entry = await showEducationDialog(context);
    if (entry != null) setState(() => _education = [..._education, entry]);
  }

  Future<void> _editEducation(int index) async {
    final entry = await showEducationDialog(context, existing: _education[index]);
    if (entry == null) return;
    setState(() {
      final list = [..._education];
      list[index] = entry;
      _education = list;
    });
  }

  void _removeEducation(int index) {
    setState(() {
      _education = [
        for (var i = 0; i < _education.length; i++)
          if (i != index) _education[i],
      ];
    });
  }

  Future<void> _addExperience() async {
    final entry = await showExperienceDialog(context);
    if (entry != null) setState(() => _experience = [..._experience, entry]);
  }

  Future<void> _editExperience(int index) async {
    final entry =
        await showExperienceDialog(context, existing: _experience[index]);
    if (entry == null) return;
    setState(() {
      final list = [..._experience];
      list[index] = entry;
      _experience = list;
    });
  }

  void _removeExperience(int index) {
    setState(() {
      _experience = [
        for (var i = 0; i < _experience.length; i++)
          if (i != index) _experience[i],
      ];
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final skills = addSkills(_skills, _skillInput.text);

    setState(() => _saving = true);
    final skillsRepo = ref.read(skillsRepositoryProvider);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw StateError('You are signed out. Please sign in again.');

      await ref.read(profileRepositoryProvider).update(
        uid: uid,
        email: widget.email,
        fields: {
          'name': _name.text.trim(),
          'phone': _phone.text.trim(),
          'photoUrl': _photo.text.trim(),
          'designation': _designation.text.trim(),
          'careerObjective': _objective.text.trim(),
          'skills': skills,
          'experienceLevel': _level?.value,
          'education': [for (final e in _education) e.toMap()],
          'experience': [for (final e in _experience) e.toMap()],
          'resumeUrl': _resume.text.trim(),
        },
      );
      await skillsRepo.saveLocal(uid, skills);
      if (mounted) ref.invalidate(mySkillsProvider);
      messenger.showSnackBar(const SnackBar(content: Text('Profile saved')));
      navigator.pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        SnackBar(content: Text('Could not save: ${friendlyError(error)}')),
      );
    }
  }

  Widget _card(String title, IconData icon, List<Widget> children) {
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
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.royalBlue),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photoOk = validatePhotoLink(_photo.text) == null;
    final photoText = _photo.text.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: Column(
                  children: [
                    UserAvatar(
                      name: _name.text,
                      photoUrl: photoOk ? _photo.text : '',
                      radius: 44,
                      onLoadFailed: () => _markPhotoFailed(photoText),
                    ),
                    if (photoOk && photoText.isNotEmpty && _failedPhoto == photoText)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Could not load this image. Make sure the file is an image and sharing is set to "Anyone with the link".',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.error, fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _card('Basic details', Icons.person_outline, [
                TextFormField(
                  controller: _photo,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Photo link (optional)',
                    helperText: 'Paste an image link, or a Google Drive link shared as "Anyone with the link"',
                    helperMaxLines: 2,
                  ),
                  validator: validatePhotoLink,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: validateFullName,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: widget.email,
                  readOnly: true,
                  enabled: false,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    helperText: 'Your sign-in email cannot be changed here',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone (optional)'),
                  validator: validatePhone,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _designation,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Designation (optional)',
                    hintText: 'Flutter Developer',
                  ),
                  validator: (v) => validateMaxLength(v, 100, 'Designation'),
                ),
              ]),
              _card('Career objective', Icons.flag_outlined, [
                TextFormField(
                  controller: _objective,
                  minLines: 3,
                  maxLines: 6,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'What kind of work are you looking for?',
                  ),
                  validator: (v) => validateMaxLength(v, 1000, 'Objective'),
                ),
              ]),
              _card('Skills', Icons.psychology_outlined, [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _skillInput,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _addSkillFromInput(),
                        decoration: const InputDecoration(
                          labelText: 'Add a skill',
                          hintText: 'Flutter, Dart',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Add skill',
                      onPressed: _addSkillFromInput,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_skills.isEmpty)
                  const Text('No skills yet',
                      style: TextStyle(color: AppColors.secondaryText))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final skill in _skills)
                        InputChip(
                          label: Text(skill),
                          backgroundColor: AppColors.royalBlueTint,
                          side: BorderSide.none,
                          onDeleted: () => setState(() {
                            _skills = [
                              for (final s in _skills)
                                if (s != skill) s,
                            ];
                          }),
                        ),
                    ],
                  ),
              ]),
              _card('Education', Icons.school_outlined, [
                if (_education.isEmpty)
                  const Text('No education added yet',
                      style: TextStyle(color: AppColors.secondaryText)),
                for (var i = 0; i < _education.length; i++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_education[i].degree,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      [_education[i].college, _education[i].year]
                          .where((s) => s.isNotEmpty)
                          .join(' · '),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _editEducation(i),
                        ),
                        IconButton(
                          tooltip: 'Remove',
                          icon: const Icon(Icons.delete_outline,
                              color: AppColors.error),
                          onPressed: () => _removeEducation(i),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _education.length >= maxEntries ? null : _addEducation,
                  icon: const Icon(Icons.add),
                  label: Text(_education.length >= maxEntries
                      ? 'Limit of $maxEntries reached'
                      : 'Add education'),
                ),
              ]),
              _card('Experience', Icons.work_outline, [
                Wrap(
                  spacing: 8,
                  children: [
                    for (final level in ExperienceLevel.values)
                      ChoiceChip(
                        label: Text(level.label),
                        selected: _level == level,
                        onSelected: (selected) =>
                            setState(() => _level = selected ? level : null),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_experience.isEmpty)
                  const Text('No work experience added yet',
                      style: TextStyle(color: AppColors.secondaryText)),
                for (var i = 0; i < _experience.length; i++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_experience[i].title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      [_experience[i].company, _experience[i].duration]
                          .where((s) => s.isNotEmpty)
                          .join(' · '),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _editExperience(i),
                        ),
                        IconButton(
                          tooltip: 'Remove',
                          icon: const Icon(Icons.delete_outline,
                              color: AppColors.error),
                          onPressed: () => _removeExperience(i),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed:
                      _experience.length >= maxEntries ? null : _addExperience,
                  icon: const Icon(Icons.add),
                  label: Text(_experience.length >= maxEntries
                      ? 'Limit of $maxEntries reached'
                      : 'Add experience'),
                ),
              ]),
              _card('Resume', Icons.description_outlined, [
                TextFormField(
                  controller: _resume,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Resume link (optional)',
                    helperText:
                        'Paste a link to your PDF, for example from Google Drive. Make sure anyone with the link can view it. Files are not uploaded to JobConnect.',
                    helperMaxLines: 4,
                  ),
                  validator: validateOptionalLink,
                ),
              ]),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          decoration: const BoxDecoration(
            color: AppColors.white,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.white),
                        )
                      : const Text('Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}