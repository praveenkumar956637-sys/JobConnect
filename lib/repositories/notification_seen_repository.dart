import 'package:shared_preferences/shared_preferences.dart';

/// Remembers, on this device, when each account last opened Notifications.
class NotificationSeenRepository {
  String _key(String uid) => 'notifications_seen_$uid';

  Future<DateTime?> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final millis = prefs.getInt(_key(uid));
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  Future<void> markSeen(String uid, DateTime when) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key(uid), when.millisecondsSinceEpoch);
  }
}