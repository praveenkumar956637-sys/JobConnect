import 'dart:convert';

class RoadmapStep {
  const RoadmapStep({required this.id, required this.title});

  final String id;
  final String title;
}

class RoadmapStage {
  const RoadmapStage({
    required this.title,
    required this.goal,
    required this.steps,
  });

  final String title;
  final String goal;
  final List<RoadmapStep> steps;
}

class Roadmap {
  const Roadmap({
    required this.id,
    required this.title,
    required this.summary,
    required this.stages,
  });

  final String id;
  final String title;
  final String summary;
  final List<RoadmapStage> stages;

  Set<String> get stepIds => {
        for (final stage in stages)
          for (final step in stage.steps) step.id,
      };

  int get totalSteps => stepIds.length;
}

/// How far along a roadmap someone is. Ticked ids that no longer exist in
/// the roadmap (after the JSON is edited) are ignored.
class RoadmapProgress {
  const RoadmapProgress({required this.completed, required this.total});

  final int completed;
  final int total;

  int get percent => total == 0 ? 0 : (completed * 100 / total).round();

  factory RoadmapProgress.of(Roadmap roadmap, Set<String> done) {
    final valid = roadmap.stepIds;
    return RoadmapProgress(
      completed: done.where(valid.contains).length,
      total: valid.length,
    );
  }
}

String _text(Object? value) => value is String ? value.trim() : '';

/// Reads the roadmap JSON. Entries with missing ids or titles are skipped
/// instead of crashing the screen. Throws [FormatException] when the text
/// is not valid JSON of the expected shape.
List<Roadmap> parseRoadmaps(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map || decoded['roadmaps'] is! List) {
    throw const FormatException('Roadmap file has no "roadmaps" list.');
  }

  final roadmaps = <Roadmap>[];
  final seenRoadmapIds = <String>{};

  for (final rawRoadmap in decoded['roadmaps'] as List) {
    if (rawRoadmap is! Map) continue;
    final id = _text(rawRoadmap['id']);
    final title = _text(rawRoadmap['title']);
    if (id.isEmpty || title.isEmpty || !seenRoadmapIds.add(id)) continue;

    final seenStepIds = <String>{};
    final stages = <RoadmapStage>[];
    final rawStages = rawRoadmap['stages'];
    if (rawStages is List) {
      for (final rawStage in rawStages) {
        if (rawStage is! Map) continue;
        final stageTitle = _text(rawStage['title']);
        if (stageTitle.isEmpty) continue;
        final steps = <RoadmapStep>[];
        final rawSteps = rawStage['steps'];
        if (rawSteps is List) {
          for (final rawStep in rawSteps) {
            if (rawStep is! Map) continue;
            final stepId = _text(rawStep['id']);
            final stepTitle = _text(rawStep['title']);
            if (stepId.isEmpty ||
                stepTitle.isEmpty ||
                !seenStepIds.add(stepId)) {
              continue;
            }
            steps.add(RoadmapStep(id: stepId, title: stepTitle));
          }
        }
        if (steps.isEmpty) continue;
        stages.add(
          RoadmapStage(
            title: stageTitle,
            goal: _text(rawStage['goal']),
            steps: steps,
          ),
        );
      }
    }
    if (stages.isEmpty) continue;

    roadmaps.add(
      Roadmap(
        id: id,
        title: title,
        summary: _text(rawRoadmap['summary']),
        stages: stages,
      ),
    );
  }
  return roadmaps;
}