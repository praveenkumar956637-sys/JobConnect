import 'dart:math' show min;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/company.dart';

/// What the "add real companies" feature needs from storage. A small
/// interface so the logic can be tested without Firebase.
abstract class CompanyStore {
  Future<List<Company>> fetchAll();

  /// Saves companies that do not exist yet (by id). Returns how many were
  /// really written.
  Future<int> addMany(List<Company> companies);
}

class CompanyRepository implements CompanyStore {
  CompanyRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _companies =>
      _db.collection('companies');

  /// Live list for the Admin screen (limited so we never download everything).
  Stream<List<Company>> watchAll({int limit = 200}) {
    return _companies.orderBy('name').limit(limit).snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => Company.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Future<List<Company>> fetchAll() async {
    final snapshot = await _companies.limit(500).get();
    return [
      for (final doc in snapshot.docs) Company.fromMap(doc.id, doc.data()),
    ];
  }

  Future<String> create(Company company) async {
    final ref = _companies.doc();
    await ref.set({
      ...company.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Writes companies with their own ids. Documents that already exist are
  /// skipped (never overwritten). Batches stay small and need no rule lookups.
  @override
  Future<int> addMany(List<Company> companies) async {
    var added = 0;
    for (var start = 0; start < companies.length; start += 20) {
      final chunk = companies.sublist(start, min(start + 20, companies.length));
      final refs = [for (final item in chunk) _companies.doc(item.id)];
      final snapshots = await Future.wait(refs.map((ref) => ref.get()));

      final batch = _db.batch();
      var pending = 0;
      for (var i = 0; i < chunk.length; i++) {
        if (snapshots[i].exists) continue;
        batch.set(refs[i], {
          ...chunk[i].toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        pending++;
      }
      if (pending > 0) {
        await batch.commit();
        added += pending;
      }
    }
    return added;
  }

  Future<void> update(Company company) {
    return _companies.doc(company.id).update({
      ...company.toMap(),
      if (company.careersUrl == null) 'careersUrl': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setPublished(String id, bool published) {
    return _companies.doc(id).update({
      'published': published,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Used as a safeguard: a company with jobs should not be deleted.
  Future<bool> hasJobs(String companyId) async {
    final snapshot = await _db
        .collection('jobs')
        .where('companyId', isEqualTo: companyId)
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  Future<void> delete(String id) => _companies.doc(id).delete();
}