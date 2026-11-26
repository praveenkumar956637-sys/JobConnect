import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/models/roadmap.dart';
import 'package:jobconnect/repositories/roadmap_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sample = '''
{
  "roadmaps": [
    {
      "id": "a", "title": "Alpha", "summary": "S",
      "stages": [
        { "title": "One", "goal": "G", "steps": [
          { "id": "a1", "title": "Step 1" },
          { "id": "a2", "title": "Step 2" },
          { "id": "a1", "title": "Duplicate id" },
          { "id": "", "title": "No id" },
          { "id": "a3" }
        ]},
        { "title": "Empty stage", "steps": [] }
      ]
    },
    { "id": "", "title": "No id", "stages": [] },
    { "id": "b", "title": "No stages" },
    "not a map"
  ]
}
''';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('parseRoadmaps', () {
    test('keeps valid entries and skips broken ones', () {
      final roadmaps = parseRoadmaps(_sample);
      expect(roadmaps.length, 1);
      final roadmap = roadmaps.single;
      expect(roadmap.id, 'a');
      expect(roadmap.stages.length, 1);
      expect(roadmap.stages.single.steps.map((s) => s.id), ['a1', 'a2']);
      expect(roadmap.totalSteps, 2);
    });

    test('throws a FormatException for the wrong shape', () {
      expect(() => parseRoadmaps('{"other": 1}'), throwsFormatException);
      expect(() => parseRoadmaps('[]'), throwsFormatException);
      expect(() => parseRoadmaps('not json'), throwsFormatException);
    });
  });

  group('RoadmapProgress', () {
    final roadmap = parseRoadmaps(_sample).single;

    test('counts only steps that exist', () {
      final progress = RoadmapProgress.of(roadmap, {'a1', 'gone'});
      expect(progress.completed, 1);
      expect(progress.total, 2);
      expect(progress.percent, 50);
    });

    test('nothing ticked is 0% and everything ticked is 100%', () {
      expect(RoadmapProgress.of(roadmap, {}).percent, 0);
      expect(RoadmapProgress.of(roadmap, {'a1', 'a2'}).percent, 100);
    });
  });

  group('the real career_roadmaps.json', () {
    final roadmaps =
        parseRoadmaps(File('assets/data/career_roadmaps.json').readAsStringSync());

    test('has the six required roadmaps', () {
      expect(
        roadmaps.map((r) => r.title).toList(),
        [
          'Flutter Developer',
          'Web Developer',
          'Python Developer',
          'Java Developer',
          'UI/UX Designer',
          'Data Analyst',
        ],
      );
    });

    test('every roadmap has stages and steps with unique ids', () {
      final allStepIds = <String>{};
      for (final roadmap in roadmaps) {
        expect(roadmap.stages.length, greaterThanOrEqualTo(3));
        for (final stage in roadmap.stages) {
          expect(stage.steps.length, greaterThanOrEqualTo(3));
        }
        for (final id in roadmap.stepIds) {
          expect(allStepIds.add(id), true, reason: 'duplicate step id $id');
        }
      }
    });
  });

  group('RoadmapProgressRepository', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('starts empty, saves, and keeps accounts and roadmaps apart', () async {
      final repository = RoadmapProgressRepository();
      expect(await repository.load('u1', 'a'), isEmpty);
      await repository.save('u1', 'a', {'a1', 'a2'});
      await repository.save('u2', 'a', {'a3'});
      await repository.save('u1', 'b', {'b1'});
      expect(await repository.load('u1', 'a'), {'a1', 'a2'});
      expect(await repository.load('u2', 'a'), {'a3'});
      expect(await repository.load('u1', 'b'), {'b1'});
    });

    test('clear removes only that roadmap', () async {
      final repository = RoadmapProgressRepository();
      await repository.save('u1', 'a', {'a1'});
      await repository.save('u1', 'b', {'b1'});
      await repository.clear('u1', 'a');
      expect(await repository.load('u1', 'a'), isEmpty);
      expect(await repository.load('u1', 'b'), {'b1'});
    });
  });
}