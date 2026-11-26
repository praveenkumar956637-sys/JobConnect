import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/admin_stats.dart';
import '../models/application.dart';
import '../models/job_report.dart';
import '../repositories/admin_repository.dart';

final adminRepositoryProvider =
    Provider<AdminRepository>((ref) => AdminRepository());

final adminStatsProvider = FutureProvider.autoDispose<AdminStats>(
  (ref) => ref.watch(adminRepositoryProvider).fetchStats(),
);

final adminApplicationsProvider =
    StreamProvider.autoDispose<List<JobApplication>>(
  (ref) => ref.watch(adminRepositoryProvider).watchApplications(),
);

final adminReportsProvider = StreamProvider.autoDispose<List<JobReport>>(
  (ref) => ref.watch(adminRepositoryProvider).watchReports(),
);