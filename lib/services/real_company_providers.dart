import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';
import 'real_company_service.dart';

final realCompanyServiceProvider = Provider<RealCompanyService>(
  (ref) => RealCompanyService(store: ref.watch(companyRepositoryProvider)),
);