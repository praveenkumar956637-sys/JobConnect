import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/repositories/skills_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('with no profile reachable, skills come from the device', () async {
    final repo = SkillsRepository();
    expect(await repo.load('u1'), isEmpty);
    await repo.saveLocal('u1', ['Flutter', 'Dart']);
    expect(await repo.load('u1'), ['Flutter', 'Dart']);
  });

  test('save keeps the device copy even if the profile cannot be written', () async {
    final repo = SkillsRepository();
    await repo.save('u1', ['SQL']);
    expect(await repo.load('u1'), ['SQL']);
  });

  test('each account has its own skills', () async {
    final repo = SkillsRepository();
    await repo.saveLocal('u1', ['A']);
    await repo.saveLocal('u2', ['B']);
    expect(await repo.load('u1'), ['A']);
    expect(await repo.load('u2'), ['B']);
  });
}