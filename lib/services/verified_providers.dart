import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/company.dart';
import 'user_providers.dart';

/// The ids of companies an Admin has marked as verified.
Set<String> verifiedCompanyIds(List<Company> companies) => {
      for (final company in companies)
        if (company.verificationStatus == VerificationStatus.verified)
          company.id,
    };

final verifiedCompanyIdsProvider = Provider.autoDispose<Set<String>>((ref) {
  final companies =
      ref.watch(publishedCompaniesProvider).value ?? const <Company>[];
  return verifiedCompanyIds(companies);
});