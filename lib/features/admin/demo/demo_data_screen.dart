import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/app_primary_button.dart';
import '../../../services/demo_cleanup_service.dart';

/// Removes the old sample companies and jobs. Nothing else is touched.
class DemoDataScreen extends StatefulWidget {
  const DemoDataScreen({super.key});

  @override
  State<DemoDataScreen> createState() => _DemoDataScreenState();
}

class _DemoDataScreenState extends State<DemoDataScreen> {
  final _service = DemoCleanupService();

  DemoCleanupCounts? _counts;
  String? _loadError;
  bool _busy = false;
  String? _resultText;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final counts = await _service.count();
      if (!mounted) return;
      setState(() => _counts = counts);
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadError = friendlyError(error));
    }
  }

  Future<void> _remove() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove demo data?'),
        content: const Text(
          'This deletes the sample companies and sample jobs. Real companies, real jobs, applications and user profiles are not touched.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Remove',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _resultText = null;
      _actionError = null;
    });
    try {
      final result = await _service.removeAll();
      if (!mounted) return;
      final kept = result.companiesKept == 0
          ? ''
          : ' ${result.companiesKept} demo companies were kept because a real job still uses them.';
      setState(() {
        _resultText =
            'Removed ${result.jobsRemoved} demo jobs and ${result.companiesRemoved} demo companies.$kept';
      });
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _actionError =
            '${friendlyError(error)} If it stopped part-way, run it again.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _card({required Widget child, Color? color}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color ?? AppColors.white,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final counts = _counts;
    final nothing =
        counts != null && counts.companies == 0 && counts.jobs == 0;
    final canRemove = counts != null && !nothing && !_busy;

    return Scaffold(
      appBar: AppBar(title: const Text('Demo data')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _card(
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Remove old sample data',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Only records that are marked as demo data and have a "demo_" id are removed. Your real companies, real jobs, applications and user profiles are never touched.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_loadError != null)
              _card(
                color: const Color(0x1ADC2626),
                child: Text(
                  _loadError!,
                  style: const TextStyle(color: AppColors.error),
                ),
              )
            else if (counts == null)
              const LinearProgressIndicator()
            else
              Text(
                nothing
                    ? 'No demo data found.'
                    : 'Found ${counts.companies} demo companies and ${counts.jobs} demo jobs.',
                style: const TextStyle(color: AppColors.secondaryText),
              ),
            const SizedBox(height: 16),
            AppPrimaryButton(
              label: 'Remove demo data',
              isLoading: _busy,
              onPressed: canRemove ? _remove : null,
            ),
            if (_loadError != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _load, child: const Text('Retry')),
            ],
            if (_resultText != null) ...[
              const SizedBox(height: 16),
              _card(
                color: const Color(0x1A16A34A),
                child: Text(
                  _resultText!,
                  style: const TextStyle(color: AppColors.success),
                ),
              ),
            ],
            if (_actionError != null) ...[
              const SizedBox(height: 16),
              _card(
                color: const Color(0x1ADC2626),
                child: Text(
                  _actionError!,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}