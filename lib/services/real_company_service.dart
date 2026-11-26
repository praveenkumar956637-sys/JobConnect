import 'package:flutter/services.dart' show rootBundle;

import '../models/company.dart';
import '../repositories/company_repository.dart';
import 'real_company_logic.dart';

class AddOutcome {
  const AddOutcome({required this.added, required this.skippedNames});

  final int added;
  final List<String> skippedNames;

  String get summary {
    final text = StringBuffer(
      added == 1 ? 'Added 1 company.' : 'Added $added companies.',
    );
    if (skippedNames.isNotEmpty) {
      text.write(
        ' Skipped ${skippedNames.length} already in JobConnect: ${skippedNames.join(', ')}.',
      );
    }
    return text.toString();
  }
}

/// Loads the bundled list of real companies and saves the ones an Admin
/// picks. Companies that already exist are skipped, never duplicated.
class RealCompanyService {
  RealCompanyService({required this.store, Future<String> Function()? loadText})
      : _loadText = loadText ?? (() => rootBundle.loadString(assetPath));

  static const String assetPath = 'assets/data/real_companies.json';

  final CompanyStore store;
  final Future<String> Function() _loadText;

  Future<RealCompanyCatalog> fetch() async {
    final String raw;
    try {
      raw = await _loadText();
    } catch (_) {
      throw const RealCompanyException(
        'Could not find assets/data/real_companies.json. Check that the file exists and restart the app.',
      );
    }
    final parsed = parseRealCompanies(raw);
    final existing = await store.fetchAll();
    return RealCompanyCatalog(
      companies: parsed.companies,
      duplicates: findDuplicates(parsed.companies, existing),
      skippedInvalid: parsed.skipped,
    );
  }

  Future<AddOutcome> addSelected(
    List<Company> selected, {
    required bool verifyAndPublish,
  }) async {
    // Check again right before saving, in case something changed.
    final existing = await store.fetchAll();
    final duplicates = findDuplicates(selected, existing);
    final toAdd = [
      for (final company in selected)
        if (!duplicates.containsKey(company.id))
          prepareRealCompany(company, verifyAndPublish: verifyAndPublish),
    ];
    final added = toAdd.isEmpty ? 0 : await store.addMany(toAdd);
    return AddOutcome(
      added: added,
      skippedNames: [
        for (final company in selected)
          if (duplicates.containsKey(company.id)) company.name,
      ],
    );
  }
}