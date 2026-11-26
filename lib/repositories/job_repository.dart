import 'dart:math' show min;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/job.dart';

/// What the import tool needs from storage (small, so it can be tested
/// without Firebase).
abstract class JobStore {
  Future<List<Job>> fetchAll();

  /// Saves new jobs. Returns how many were written.
  Future<int> addMany(List<Job> jobs);
}

class JobRepository implements JobStore {
  JobRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _jobs => _db.collection('jobs');

  /// Live list for the Admin screen (newest first, limited).
  Stream<List<Job>> watchAll({int limit = 200}) {
    return _jobs
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Job.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Future<List<Job>> fetchAll() async {
    final snapshot = await _jobs.limit(500).get();
    return [
      for (final doc in snapshot.docs) Job.fromMap(doc.id, doc.data()),
    ];
  }

  Future<String> create(Job job) async {
    final ref = _jobs.doc();
    await ref.set({
      ...job.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Each new job needs one rule lookup (the company must exist), and a batch
  /// may do at most 20, so batches stay small.
  @override
  Future<int> addMany(List<Job> jobs) async {
    var added = 0;
    for (var start = 0; start < jobs.length; start += 10) {
      final chunk = jobs.sublist(start, min(start + 10, jobs.length));
      final batch = _db.batch();
      for (final job in chunk) {
        batch.set(_jobs.doc(), {
          ...job.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      added += chunk.length;
    }
    return added;
  }

  Future<void> update(Job job) {
    return _jobs.doc(job.id).update({
      ...job.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setStatus(String id, JobStatus status) {
    return _jobs.doc(id).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Safeguard: a job that people applied to should be closed, not deleted.
  Future<bool> hasApplications(String jobId) async {
    final snapshot = await _db
        .collection('applications')
        .where('jobId', isEqualTo: jobId)
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  Future<void> delete(String id) => _jobs.doc(id).delete();
}