import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A person's skills. The profile (users/{uid}) is the main copy; a copy is
/// also kept on this device so skills still load when the profile cannot be
/// reached.
class SkillsRepository {
  SkillsRepository([this._firestore]);

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  String _key(String uid) => 'my_skills_$uid';

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('users').doc(uid);

  Future<List<String>> _loadLocal(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key(uid)) ?? <String>[];
  }

  /// Saves only the on-device copy.
  Future<void> saveLocal(String uid, List<String> skills) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key(uid), skills);
  }

  Future<void> _saveRemote(String uid, List<String> skills) async {
    await _doc(uid).update({
      'skills': skills,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Profile skills when the profile has a skills list; otherwise the
  /// on-device skills (which are copied to the profile once).
  Future<List<String>> load(String uid) async {
    final local = await _loadLocal(uid);
    try {
      final snapshot = await _doc(uid).get();
      final raw = snapshot.data()?['skills'];
      if (raw is List) {
        final remote = [
          for (final item in raw)
            if (item is String && item.trim().isNotEmpty) item.trim(),
        ];
        await saveLocal(uid, remote);
        return remote;
      }
      if (snapshot.exists && local.isNotEmpty) {
        await _saveRemote(uid, local);
      }
    } catch (_) {
      // Profile not reachable: the device copy is still correct.
    }
    return local;
  }

  /// Saves to the device and to the profile.
  Future<void> save(String uid, List<String> skills) async {
    await saveLocal(uid, skills);
    try {
      await _saveRemote(uid, skills);
    } catch (_) {
      // The device copy is saved; the profile copy catches up on a later save.
    }
  }
}