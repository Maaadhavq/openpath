import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openpath_student/engine.dart';

void main() {
  final engine = OpenPathEngine.fromJson(
    File('assets/questions.json').readAsStringSync(),
    File('assets/paths.json').readAsStringSync(),
    File('assets/prompts.json').readAsStringSync(),
  );
  final fixture = File('../tests/fixtures/student_journeys.v1.json');
  final journeys =
      (jsonDecode(fixture.readAsStringSync()) as JsonMap)['cases'] as List;

  for (final journey in journeys.cast<JsonMap>()) {
    test('matches the reference journey ${journey['id']}', () {
      final input = journey['input'] as JsonMap;
      final expected = journey['expected'] as JsonMap;
      final answers = Map<String, String>.from(input['answers'] as Map);
      final profile = input['profile'] as JsonMap;
      final done = Set<String>.from(input['completed_tasks'] as List);
      final pathId = input['selected_path'] as String?;
      final path = engine.pathById[pathId];

      final recommendations = engine.recommend(answers, profile);
      expect(
        recommendations.picks.map((pick) => pick['path']['id']),
        expected['path_ids'],
      );
      expect(recommendations.wild?['path']['id'], expected['wildcard_path_id']);

      final evaluations = engine.evaluateAll(profile, path);
      expect({
        for (final evaluation in evaluations)
          evaluation['scheme']['id']: evaluation['status'],
      }, expected['scheme_statuses']);

      final plan = path == null
          ? null
          : engine.makePlan(path, profile, evaluations);
      expect(plan?.map((week) => week.length), expected['week_sizes']);
      expect(
        engine.progressOf(answers, pathId, plan, done, profile),
        expected['shared_progress'],
      );
    });
  }

  test('reroutes unfinished work in order while preserving identifiers', () {
    final path = engine.pathById['labtech']!;
    final profile = kavyaProfile;
    final plan = engine.makePlan(path, profile);
    final moved = engine.reroute(plan, {'t2'});
    List<List<String>> ids(Plan weeks) => [
      for (final week in weeks) [for (final task in week) task['id'] as String],
    ];

    expect(ids(plan), [
      ['t1', 't2'],
      ['t3', 't4', 't5'],
      ['t6'],
      ['t7'],
    ]);
    expect(ids(moved), [
      ['t2'],
      ['t1', 't3', 't4', 't5'],
      ['t6'],
      ['t7'],
    ]);
    final progress = engine.progressOf(kavyaAnswers, 'labtech', moved, {
      't2',
    }, profile);
    expect(progress['weeks'], ['1/1', '0/4', '0/1', '0/1']);
    expect(progress['next_task'], 'lesson');
    expect(engine.reroute(plan, {'t1', 't2', 't3', 't4', 't5', 't6'}), plan);
  });

  test('recommendation depends on the answers alone', () {
    final initial = engine.recommend(kavyaAnswers, kavyaProfile);
    final changed = engine.recommend(kavyaAnswers, {
      ...kavyaProfile,
      'gender': 'boy',
      'income': 'gt8',
      'school': 'private',
    });
    expect(changed.picks, initial.picks);
    expect(changed.wild, initial.wild);
  });
}
