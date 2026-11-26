import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_primary_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../models/company.dart';
import '../../../services/providers.dart';

String? _nullIfEmpty(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Add a new company, or edit an existing one when [company] is given.
class CompanyFormScreen extends ConsumerStatefulWidget {
  const CompanyFormScreen({super.key, this.company});

  final Company? company;

  @override
  ConsumerState<CompanyFormScreen> createState() => _CompanyFormScreenState();
}

class _CompanyFormScreenState extends ConsumerState<CompanyFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _industry;
  late final TextEditingController _location;
  late final TextEditingController _description;
  late final TextEditingController _website;
  late final TextEditingController _logoUrl;
  late final TextEditingController _careersUrl;
  late bool _isDemo;
  late bool _published;
  late VerificationStatus _verification;

  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.company != null;

  @override
  void initState() {
    super.initState();
    final c = widget.company;
    _name = TextEditingController(text: c?.name ?? '');
    _industry = TextEditingController(text: c?.industry ?? '');
    _location = TextEditingController(text: c?.location ?? '');
    _description = TextEditingController(text: c?.description ?? '');
    _website = TextEditingController(text: c?.website ?? '');
    _logoUrl = TextEditingController(text: c?.logoUrl ?? '');
    _careersUrl = TextEditingController(text: c?.careersUrl ?? '');
    _isDemo = c?.isDemo ?? false;
    _published = c?.published ?? false;
    _verification = c?.verificationStatus ?? VerificationStatus.unverified;
  }

  @override
  void dispose() {
    _name.dispose();
    _industry.dispose();
    _location.dispose();
    _description.dispose();
    _website.dispose();
    _logoUrl.dispose();
    _careersUrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    final repository = ref.read(companyRepositoryProvider);
    final draft = Company(
      id: widget.company?.id ?? '',
      name: _name.text.trim(),
      industry: _industry.text.trim(),
      location: _location.text.trim(),
      description: _description.text.trim(),
      website: _nullIfEmpty(_website.text),
      logoUrl: _nullIfEmpty(_logoUrl.text),
      careersUrl: _nullIfEmpty(_careersUrl.text),
      isDemo: _isDemo,
      verificationStatus: _verification,
      published: _published,
    );

    try {
      if (_isEdit) {
        await repository.update(draft);
      } else {
        await repository.create(draft);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit company' : 'Add company')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTextField(
                      controller: _name,
                      label: 'Company name',
                      icon: Icons.business_outlined,
                      enabled: !_saving,
                      maxLength: 120,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          Validators.requiredText(v, 'a company name', max: 120),
                    ),
                    const SizedBox(height: 8),
                    AppTextField(
                      controller: _industry,
                      label: 'Industry',
                      icon: Icons.category_outlined,
                      enabled: !_saving,
                      maxLength: 80,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          Validators.requiredText(v, 'an industry', max: 80),
                    ),
                    const SizedBox(height: 8),
                    AppTextField(
                      controller: _location,
                      label: 'Location',
                      icon: Icons.place_outlined,
                      enabled: !_saving,
                      maxLength: 120,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          Validators.requiredText(v, 'a location', max: 120),
                    ),
                    const SizedBox(height: 8),
                    AppTextField(
                      controller: _description,
                      label: 'Description',
                      icon: Icons.notes_outlined,
                      enabled: !_saving,
                      maxLines: 5,
                      maxLength: 4000,
                      textCapitalization: TextCapitalization.sentences,
                      validator: (v) => Validators.requiredText(
                          v, 'a description', max: 4000),
                    ),
                    const SizedBox(height: 8),
                    AppTextField(
                      controller: _website,
                      label: 'Website (optional)',
                      icon: Icons.language,
                      enabled: !_saving,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.next,
                      validator: Validators.optionalUrl,
                    ),
                    const SizedBox(height: 8),
                    AppTextField(
                      controller: _careersUrl,
                      label: 'Careers page (optional)',
                      icon: Icons.work_outline,
                      enabled: !_saving,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.next,
                      validator: Validators.optionalUrl,
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _logoUrl,
                      label: 'Logo image link (optional)',
                      icon: Icons.image_outlined,
                      enabled: !_saving,
                      keyboardType: TextInputType.url,
                      helperText:
                          'Paste a link to an image you have permission to use. File upload comes later.',
                      validator: (v) => Validators.optionalUrl(v, max: 1000),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<VerificationStatus>(
                      initialValue: _verification,
                      decoration: appInputDecoration(
                        label: 'Verification status',
                        icon: Icons.verified_outlined,
                      ),
                      items: [
                        for (final status in VerificationStatus.values)
                          DropdownMenuItem<VerificationStatus>(
                            value: status,
                            child: Text(status.label),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) => setState(
                                () => _verification = value ?? _verification,
                              ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Demo / sample company'),
                      subtitle: const Text(
                        'Marks this as sample data, not a real employer.',
                      ),
                      value: _isDemo,
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _isDemo = value),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Published'),
                      subtitle: const Text(
                        'Only published companies are visible to users.',
                      ),
                      value: _published,
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _published = value),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0x1ADC2626),
                          borderRadius: BorderRadius.circular(AppTheme.radius),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    AppPrimaryButton(
                      label: _isEdit ? 'Save changes' : 'Add company',
                      isLoading: _saving,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}