import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/open_link.dart';
import '../../../core/widgets/app_primary_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../services/job_import_logic.dart';
import '../../../services/job_import_providers.dart';

const Color _warningColor = Color(0xFFB45309);

/// Paste real job rows, check them, then import. Nothing is saved until the
/// Admin taps Import.
class JobImportScreen extends ConsumerStatefulWidget {
  const JobImportScreen({super.key});

  @override
  ConsumerState<JobImportScreen> createState() => _JobImportScreenState();
}

class _JobImportScreenState extends ConsumerState<JobImportScreen> {
  final _text = TextEditingController();
  List<ImportRow>? _rows;
  bool _checking = false;
  bool _importing = false;
  bool _verifyAndPublish = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _message(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _copyTemplate() async {
    await Clipboard.setData(const ClipboardData(text: jobImportTemplate));
    if (!mounted) return;
    _message('Template copied. Paste it into Notepad or Excel and add your rows.');
  }

  Future<void> _check() async {
    if (_checking || _importing) return;
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final rows = await ref.read(jobImportServiceProvider).check(_text.text);
      if (!mounted) return;
      setState(() => _rows = rows);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _import() async {
    final rows = _rows;
    if (rows == null || _importing) return;
    final ready = rows.where((r) => r.importable).length;
    if (ready == 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Import $ready jobs?'),
        content: Text(
          _verifyAndPublish
              ? 'They will be saved as Published and marked "Official posting checked". Only continue if you opened every link and each is a real, open posting.'
              : 'They will be saved as Drafts. You can publish each one later from Jobs.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _importing = true);
    final service = ref.read(jobImportServiceProvider);
    try {
      final outcome = await service.importRows(
        rows,
        verifyAndPublish: _verifyAndPublish,
      );
      if (!mounted) return;
      _message(outcome.summary);
      try {
        final fresh = await service.check(_text.text);
        if (!mounted) return;
        setState(() => _rows = fresh);
      } catch (_) {
        // The save worked; the list will refresh on the next check.
      }
    } catch (error) {
      if (!mounted) return;
      _message(
        '${friendlyError(error)} Tap Import again to retry. Jobs already saved are skipped.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _importing = false);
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
    final rows = _rows;
    final busy = _checking || _importing;
    final ready = rows == null ? 0 : rows.where((r) => r.importable).length;
    final problems = rows == null
        ? 0
        : rows.where((r) => r.state == ImportRowState.error).length;
    final duplicates = rows == null
        ? 0
        : rows.where((r) => r.state == ImportRowState.duplicate).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Import real jobs')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _card(
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add real jobs from official careers pages',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '1. Open a company\'s official careers page and pick a real, currently open job.\n'
                    '2. Add one line per job: Company | Job title | Location | Work | Type | Experience | Skills | Description | Official job link.\n'
                    '3. The company must already be in JobConnect. Do not add salaries or invent details.\n'
                    '4. Paste the lines below, tap Check rows, review, then Import.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _text,
              enabled: !busy,
              minLines: 8,
              maxLines: 20,
              keyboardType: TextInputType.multiline,
              decoration: appInputDecoration(
                label: 'Paste job rows here',
                icon: Icons.content_paste,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : _copyTemplate,
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Copy template'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppPrimaryButton(
                    label: 'Check rows',
                    isLoading: _checking,
                    onPressed: busy ? null : _check,
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              _card(
                color: const Color(0x1ADC2626),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ],
            if (rows != null) ...[
              const SizedBox(height: 20),
              if (rows.isEmpty)
                const Text(
                  'No job rows found. Paste at least one line.',
                  style: TextStyle(color: AppColors.secondaryText),
                )
              else ...[
                Text(
                  '$ready ready \u00B7 $problems with problems \u00B7 $duplicates already added',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                for (final row in rows) ...[
                  _RowTile(row: row),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'I opened every link and each is a real, open posting',
                  ),
                  subtitle: const Text(
                    'On: saved as Published and "Official posting checked". Off: saved as Draft so you can check later.',
                  ),
                  value: _verifyAndPublish,
                  onChanged: busy
                      ? null
                      : (value) => setState(() => _verifyAndPublish = value),
                ),
                const SizedBox(height: 8),
                AppPrimaryButton(
                  label: ready == 0 ? 'Import jobs' : 'Import $ready jobs',
                  isLoading: _importing,
                  onPressed: (ready == 0 || busy) ? null : _import,
                ),
              ],
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _RowTile extends StatelessWidget {
  const _RowTile({required this.row});

  final ImportRow row;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;
    final String label;
    switch (row.state) {
      case ImportRowState.ok:
        color = AppColors.success;
        icon = Icons.check_circle_outline;
        label = 'Ready';
      case ImportRowState.warning:
        color = _warningColor;
        icon = Icons.warning_amber_outlined;
        label = 'Check the link';
      case ImportRowState.error:
        color = AppColors.error;
        icon = Icons.error_outline;
        label = 'Problem';
      case ImportRowState.duplicate:
        color = AppColors.secondaryText;
        icon = Icons.copy_all_outlined;
        label = 'Already added';
    }

    final job = row.job;
    final heading = job != null
        ? '${job.title} \u00B7 ${row.companyName}'
        : (row.raw.length > 80 ? '${row.raw.substring(0, 80)}...' : row.raw);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  heading,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  'Line ${row.lineNumber} \u00B7 $label',
                  style: TextStyle(color: color, fontSize: 13),
                ),
                for (final message in row.errors)
                  Text(message,
                      style: const TextStyle(
                          color: AppColors.error, fontSize: 13)),
                for (final message in row.warnings)
                  Text(message,
                      style:
                          const TextStyle(color: _warningColor, fontSize: 13)),
                if (row.duplicateReason != null)
                  Text(row.duplicateReason!,
                      style: const TextStyle(
                          color: AppColors.secondaryText, fontSize: 13)),
                if (job != null && job.applyUrl != null)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: () => openLink(context, job.applyUrl),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('Open posting'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}