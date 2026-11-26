import 'dart:convert';

import '../models/company.dart';

const String realCompanyIdPrefix = 'real_';

class RealCompanyException implements Exception {
  const RealCompanyException(this.message);

  final String message;

  @override
  String toString() => message;
}

class RealCompanyParse {
  const RealCompanyParse({required this.companies, required this.skipped});

  final List<Company> companies;

  /// Entries that were ignored because they were incomplete or unsafe.
  final int skipped;
}

class RealCompanyCatalog {
  const RealCompanyCatalog({
    required this.companies,
    required this.duplicates,
    required this.skippedInvalid,
  });

  final List<Company> companies;

  /// company id -> why it cannot be added again.
  final Map<String, String> duplicates;
  final int skippedInvalid;

  Set<String> get selectableIds => {
        for (final company in companies)
          if (!duplicates.containsKey(company.id)) company.id,
      };
}

bool isHttpsUrl(String? value, {int max = 300}) {
  if (value == null || value.isEmpty || value.length > max) return false;
  final uri = Uri.tryParse(value);
  return uri != null && uri.scheme == 'https' && uri.host.contains('.');
}

/// Reads the bundled company file. Every company is returned as a real
/// (not demo), unpublished, "pending review" company: nothing is trusted
/// as verified until an Admin checks it.
RealCompanyParse parseRealCompanies(String raw) {
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    throw const RealCompanyException('The company data file is not valid JSON.');
  }
  if (decoded is! Map || decoded['companies'] is! List) {
    throw const RealCompanyException(
      'The company data file must contain a "companies" list.',
    );
  }

  final seen = <String>{};
  final companies = <Company>[];
  var skipped = 0;
  for (final item in decoded['companies'] as List) {
    if (item is! Map) {
      skipped++;
      continue;
    }
    final map = Map<String, dynamic>.from(item);
    final id = map['id'];
    if (id is! String ||
        !id.startsWith(realCompanyIdPrefix) ||
        id.length > 60 ||
        seen.contains(id)) {
      skipped++;
      continue;
    }
    final base = Company.fromMap(id, map);
    final careers = base.careersUrl;
    final logo = base.logoUrl;
    final ok = base.name.isNotEmpty &&
        base.name.length <= 120 &&
        base.industry.isNotEmpty &&
        base.industry.length <= 80 &&
        base.location.isNotEmpty &&
        base.location.length <= 120 &&
        base.description.isNotEmpty &&
        base.description.length <= 4000 &&
        isHttpsUrl(base.website) &&
        (careers == null || isHttpsUrl(careers)) &&
        (logo == null || isHttpsUrl(logo, max: 1000));
    if (!ok) {
      skipped++;
      continue;
    }
    seen.add(id);
    companies.add(base.copyWith(
      isDemo: false,
      verificationStatus: VerificationStatus.pending,
      published: false,
    ));
  }
  return RealCompanyParse(companies: companies, skipped: skipped);
}

String normalizeCompanyName(String name) =>
    name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

/// "https://www.tcs.com/x" -> "tcs.com"
String? hostOf(String? url) {
  if (url == null) return null;
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.host.isEmpty) return null;
  final host = uri.host.toLowerCase();
  return host.startsWith('www.') ? host.substring(4) : host;
}

/// Which candidates already exist: same id, same name (ignoring case,
/// spaces and punctuation) or same website host.
Map<String, String> findDuplicates(
  List<Company> candidates,
  List<Company> existing,
) {
  final ids = <String>{for (final c in existing) c.id};
  final names = <String>{for (final c in existing) normalizeCompanyName(c.name)};
  final hosts = <String>{};
  for (final c in existing) {
    final host = hostOf(c.website);
    if (host != null) hosts.add(host);
  }

  final result = <String, String>{};
  for (final c in candidates) {
    if (ids.contains(c.id)) {
      result[c.id] = 'Already added';
    } else if (names.contains(normalizeCompanyName(c.name))) {
      result[c.id] = 'A company with this name already exists';
    } else {
      final host = hostOf(c.website);
      if (host != null && hosts.contains(host)) {
        result[c.id] = 'A company with this website already exists';
      }
    }
  }
  return result;
}

/// Applies the Admin's choice when saving.
Company prepareRealCompany(Company company, {required bool verifyAndPublish}) {
  return company.copyWith(
    isDemo: false,
    verificationStatus: verifyAndPublish
        ? VerificationStatus.verified
        : VerificationStatus.pending,
    published: verifyAndPublish,
  );
}

Set<String> toggleId(Set<String> selected, String id) {
  final next = {...selected};
  if (!next.remove(id)) next.add(id);
  return next;
}