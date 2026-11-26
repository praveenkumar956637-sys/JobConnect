import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/company.dart';
import '../models/job.dart';

/// Marks where the next page of jobs starts.
typedef JobCursor = DocumentSnapshot<Map<String, dynamic>>;

class JobPage {
  const JobPage({
    required this.jobs,
    required this.cursor,
    required this.hasMore,
  });

  final List<Job> jobs;
  final JobCursor? cursor;
  final bool hasMore;
}

/// Read-only access to what ordinary users may see:
/// published companies and published jobs.
class CatalogRepository {
  CatalogRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<List<Company>> fetchPublishedCompanies({int limit = 200}) async {
    final snapshot = await _db
        .collection('companies')
        .where('published', isEqualTo: true)
        .limit(limit)
        .get();
    return [
      for (final doc in snapshot.docs) Company.fromMap(doc.id, doc.data()),
    ];
  }

  /// One page of published jobs, newest first.
  Future<JobPage> fetchPublishedJobs({JobCursor? after, int limit = 30}) async {
    Query<Map<String, dynamic>> query = _db
        .collection('jobs')
        .where('status', isEqualTo: JobStatus.published.name)
        .orderBy('createdAt', descending: true)
        .limit(limit);
    if (after != null) {
      query = query.startAfterDocument(after);
    }
    final snapshot = await query.get();
    return JobPage(
      jobs: [
        for (final doc in snapshot.docs) Job.fromMap(doc.id, doc.data()),
      ],
      cursor: snapshot.docs.isEmpty ? after : snapshot.docs.last,
      hasMore: snapshot.docs.length == limit,
    );
  }

  /// Published jobs for one company, sorted by title.
  Future<List<Job>> fetchPublishedJobsByCompany(
    String companyId, {
    int limit = 50,
  }) async {
    final snapshot = await _db
        .collection('jobs')
        .where('status', isEqualTo: JobStatus.published.name)
        .where('companyId', isEqualTo: companyId)
        .limit(limit)
        .get();
    final jobs = [
      for (final doc in snapshot.docs) Job.fromMap(doc.id, doc.data()),
    ]..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return jobs;
  }
  /// A single job, or null if it is missing, closed, or not published.
  Future<Job?> getPublishedJob(String id) async {
    try {
      final doc = await _db.collection('jobs').doc(id).get();
      if (!doc.exists) return null;
      final job = Job.fromMap(doc.id, doc.data());
      return job.status == JobStatus.published ? job : null;
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied' || error.code == 'not-found') {
        return null;
      }
      rethrow;
    }
  }
}