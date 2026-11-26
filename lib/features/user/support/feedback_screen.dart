import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../services/feedback_providers.dart';
import '../../../services/profile_providers.dart';
import 'support_logic.dart';

class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _message = TextEditingController();
  FeedbackCategory? _category;
  bool _categoryMissing = false;
  bool _sending = false;
  bool _sent = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending) return;
    final formOk = _formKey.currentState!.validate();
    setState(() => _categoryMissing = _category == null);
    if (!formOk || _category == null) return;

    final user = FirebaseAuth.instance.currentUser;
    final messenger = ScaffoldMessenger.of(context);
    if (user == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('You are signed out. Please sign in again.')),
      );
      return;
    }
    final repo = ref.read(feedbackRepositoryProvider);
    final name = ref.read(userProfileProvider).value?.name ?? '';
    final category = _category!;

    setState(() => _sending = true);
    try {
      await repo.submit(
        uid: user.uid,
        email: user.email ?? widget.email,
        name: name,
        category: category.value,
        message: _message.text,
      );
      if (!mounted) return;
      setState(() {
        _sending = false;
        _sent = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      messenger.showSnackBar(
        SnackBar(content: Text('Could not send: ${friendlyError(error)}')),
      );
    }
  }

  void _reset() {
    setState(() {
      _sent = false;
      _category = null;
      _categoryMissing = false;
      _message.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Feedback')),
      body: SafeArea(child: _sent ? _buildThanks(context) : _buildForm()),
    );
  }

  Widget _buildThanks(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, size: 64, color: AppColors.success),
            const SizedBox(height: 16),
            const Text('Thank you!',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text(
              'Your feedback was sent to the JobConnect team.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondaryText),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
            TextButton(onPressed: _reset, child: const Text('Send more feedback')),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Tell us what is working, what is not, or what you would like to see.',
            style: TextStyle(color: AppColors.secondaryText),
          ),
          const SizedBox(height: 20),
          const Text('Category',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in FeedbackCategory.values)
                ChoiceChip(
                  label: Text(category.label),
                  selected: _category == category,
                  onSelected: _sending
                      ? null
                      : (selected) => setState(() {
                            _category = selected ? category : null;
                            _categoryMissing = false;
                          }),
                ),
            ],
          ),
          if (_categoryMissing)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Choose a category',
                  style: TextStyle(color: AppColors.error, fontSize: 12)),
            ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _message,
            enabled: !_sending,
            minLines: 5,
            maxLines: 10,
            maxLength: feedbackMaxLength,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Your message',
              alignLabelWithHint: true,
            ),
            validator: validateFeedbackMessage,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _sending ? null : _submit,
            icon: _sending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.white),
                  )
                : const Icon(Icons.send),
            label: Text(_sending ? 'Sending...' : 'Send feedback'),
          ),
        ],
      ),
    );
  }
}