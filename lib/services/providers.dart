import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/company.dart';
import '../models/job.dart';
import '../repositories/company_repository.dart';
import '../repositories/job_repository.dart';
import 'auth_service.dart';
import 'role_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());
final roleServiceProvider = Provider<RoleService>((ref) => RoleService());

final companyRepositoryProvider =
    Provider<CompanyRepository>((ref) => CompanyRepository());

final jobRepositoryProvider = Provider<JobRepository>((ref) => JobRepository());

/// Auto-disposed so Firestore listeners stop when the screen closes
/// (and are not left running after sign-out).
final adminCompaniesProvider = StreamProvider.autoDispose<List<Company>>(
  (ref) => ref.watch(companyRepositoryProvider).watchAll(),
);

final adminJobsProvider = StreamProvider.autoDispose<List<Job>>(
  (ref) => ref.watch(jobRepositoryProvider).watchAll(),
);