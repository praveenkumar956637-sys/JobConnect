import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'job_import_service.dart';
import 'providers.dart';

final jobImportServiceProvider = Provider<JobImportService>(
  (ref) => JobImportService(
    jobs: ref.watch(jobRepositoryProvider),
    companies: ref.watch(companyRepositoryProvider),
  ),
);