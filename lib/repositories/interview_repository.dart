import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/interview.dart';

/// Loads the practice questions from the bundled JSON file (works offline).
class InterviewRepository {
  InterviewRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const assetPath = 'assets/data/interview_questions.json';

  final AssetBundle _bundle;

  Future<List<InterviewQuestion>> load() async {
    final questions =
        parseInterviewQuestions(await _bundle.loadString(assetPath));
    if (questions.isEmpty) {
      throw const FormatException('No usable interview questions were found.');
    }
    return questions;
  }
}

/// Keeps each account's practice results on this device only.
class InterviewStatsRepository {
  String _key(String uid, String category) => 'interview_${uid}_$category';

  Future<QuizStats> load(String uid, String category) async {
    final prefs = await SharedPreferences.getInstance();
    return QuizStats.fromJsonString(prefs.getString(_key(uid, category)));
  }

  Future<void> save(String uid, String category, QuizStats stats) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(uid, category), stats.toJsonString());
  }
}