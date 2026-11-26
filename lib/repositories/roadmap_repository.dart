import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/roadmap.dart';

/// Loads the roadmaps from the bundled JSON file (works offline).
class RoadmapRepository {
  RoadmapRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const assetPath = 'assets/data/career_roadmaps.json';

  final AssetBundle _bundle;

  Future<List<Roadmap>> load() async {
    final roadmaps = parseRoadmaps(await _bundle.loadString(assetPath));
    if (roadmaps.isEmpty) {
      throw const FormatException('No usable roadmaps were found.');
    }
    return roadmaps;
  }
}

/// Keeps each account's ticked steps on this device only.
class RoadmapProgressRepository {
  String _key(String uid, String roadmapId) => 'roadmap_${uid}_$roadmapId';

  Future<Set<String>> load(String uid, String roadmapId) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_key(uid, roadmapId)) ?? <String>[]).toSet();
  }

  Future<void> save(String uid, String roadmapId, Set<String> done) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key(uid, roadmapId), done.toList()..sort());
  }

  Future<void> clear(String uid, String roadmapId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(uid, roadmapId));
  }
}