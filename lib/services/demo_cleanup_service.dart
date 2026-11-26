import 'package:cloud_firestore/cloud_firestore.dart';

/// A record is only treated as demo data when BOTH are true: its id starts
/// with "demo_" and it is flagged isDemo. Real records are never matched.
bool isClearlyDemo(String id, Map<String, dynamic>? data) {
  return id.startsWith('demo_') && data?['isDemo'] == true;
}

class DemoCleanupCounts {
  const DemoCleanupCounts({required this.companies, required this.jobs});

  final int companies;
  final int jobs;
}

class DemoCleanupResult {
  const DemoCleanupResult({
    required this.jobsRemoved,
    required this.companiesRemoved,
    required this.companiesKept,
  });

  final int jobsRemoved;
  final int companiesRemoved;

  /// Demo companies kept because a real (non-demo) job still uses them.
  final int companiesKept;
}

/// Removes the old sample companies and jobs. Applications, user profiles
/// and real records are never touched.
class DemoCleanupService {
  DemoCleanupService({this.firestore});

  final FirebaseFirestore? firestore;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;

  Future<List<DocumentReference<Map<String, dynamic>>>> _findDemo(
    String collection,
  ) async {
    final snapshot = await _db
        .collection(collection)
        .where('isDemo', isEqualTo: true)
        .limit(500)
        .get();
    return [
      for (final doc in snapshot.docs)
        if (isClearlyDemo(doc.id, doc.data())) doc.reference,
    ];
  }

  Future<DemoCleanupCounts> count() async {
    final companies = await _findDemo('companies');
    final jobs = await _findDemo('jobs');
    return DemoCleanupCounts(companies: companies.length, jobs: jobs.length);
  }

  Future<int> _deleteAll(
    List<DocumentReference<Map<String, dynamic>>> refs,
  ) async {
    var deleted = 0;
    for (var start = 0; start < refs.length; start += 100) {
      final end = start + 100 > refs.length ? refs.length : start + 100;
      final batch = _db.batch();
      for (final ref in refs.sublist(start, end)) {
        batch.delete(ref);
      }
      await batch.commit();
      deleted += end - start;
    }
    return deleted;
  }

  Future<bool> _hasJobs(DocumentReference<Map<String, dynamic>> company) async {
    final snapshot = await _db
        .collection('jobs')
        .where('companyId', isEqualTo: company.id)
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  Future<DemoCleanupResult> removeAll() async {
    final jobRefs = await _findDemo('jobs');
    final jobsRemoved = await _deleteAll(jobRefs);

    final companyRefs = await _findDemo('companies');
    final stillUsed = await Future.wait(companyRefs.map(_hasJobs));
    final deletable = <DocumentReference<Map<String, dynamic>>>[];
    var kept = 0;
    for (var i = 0; i < companyRefs.length; i++) {
      if (stillUsed[i]) {
        kept++;
      } else {
        deletable.add(companyRefs[i]);
      }
    }
    final companiesRemoved = await _deleteAll(deletable);

    return DemoCleanupResult(
      jobsRemoved: jobsRemoved,
      companiesRemoved: companiesRemoved,
      companiesKept: kept,
    );
  }
}