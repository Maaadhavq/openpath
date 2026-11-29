import 'dart:convert';

part 'engine_content.dart';

typedef JsonMap = Map<String, dynamic>;
typedef Plan = List<List<JsonMap>>;

JsonMap l(String ta, String en) => {'ta': ta, 'en': en};

JsonMap blankProfile() => {
  'gender': null,
  'cls': null,
  'school': null,
  'since6': null,
  'medium': null,
  'community': null,
  'income': null,
  'firstGen': null,
  'top20': null,
  'docs': {for (final id in docs.keys) id: null},
};

JsonMap get kavyaProfile => {
  'gender': 'girl',
  'cls': 10,
  'school': 'govt',
  'since6': true,
  'medium': 'tamil',
  'community': 'MBC',
  'income': '1to2.5',
  'firstGen': true,
  'top20': null,
  'docs': {'aadhaar': true, 'bank': false, 'income': false, 'community': true},
};

class OpenPathEngine {
  OpenPathEngine.fromJson(
    String questionsJson,
    String pathsJson, [
    String? promptsJson,
  ]) : questions = List<JsonMap>.from(jsonDecode(questionsJson) as List),
       paths = List<JsonMap>.from(jsonDecode(pathsJson) as List),
       prompts = promptsJson == null
           ? const {}
           : jsonDecode(promptsJson) as JsonMap;

  final List<JsonMap> questions;
  final List<JsonMap> paths;
  final JsonMap prompts;
  late final Map<String, JsonMap> pathById = {
    for (final path in paths) path['id'] as String: path,
  };

  Map<String, num> skillsFrom(Map<String, String> answers) {
    final skills = <String, num>{};
    for (final question in questions) {
      for (final option in question['opts'] as List) {
        if (option['id'] != answers[question['id']]) continue;
        for (final entry in (option['tags'] as JsonMap).entries) {
          skills.update(
            entry.key,
            (score) => score + (entry.value as num),
            ifAbsent: () => entry.value as num,
          );
        }
        break;
      }
    }
    return skills;
  }

  String? primaryTag(JsonMap path) {
    String? best;
    num? bestWeight;
    for (final entry in (path['tags'] as JsonMap).entries) {
      final weight = entry.value as num;
      if (bestWeight == null || weight > bestWeight) {
        best = entry.key;
        bestWeight = weight;
      }
    }
    return best;
  }

  ({List<JsonMap> picks, JsonMap? wild}) recommend(
    Map<String, String> answers, [
    JsonMap? profile,
  ]) {
    final skills = skillsFrom(answers);
    final pool = paths.indexed.map((entry) {
      final (index, path) = entry;
      final score = (path['tags'] as JsonMap).entries.fold<num>(
        0,
        (score, tag) => score + (tag.value as num) * (skills[tag.key] ?? 0),
      );
      return <String, dynamic>{'path': path, 'score': score, 'i': index};
    }).toList();
    int compare(JsonMap a, JsonMap b) {
      final scores = (b['score'] as num).compareTo(a['score'] as num);
      return scores == 0 ? (a['i'] as int).compareTo(b['i'] as int) : scores;
    }

    pool.sort(compare);

    final picks = <JsonMap>[];
    final usedTags = <String?>{};
    var usualPicked = false;
    while (picks.length < 3 && pool.isNotEmpty) {
      JsonMap? best;
      num? bestValue;
      for (final candidate in pool) {
        final path = candidate['path'] as JsonMap;
        if (path['usual'] == true && usualPicked) continue;
        final value =
            (candidate['score'] as num) -
            (usedTags.contains(primaryTag(path)) ? 2 : 0);
        if (bestValue == null || value > bestValue) {
          best = candidate;
          bestValue = value;
        }
      }
      if (best == null) break;
      pool.remove(best);
      picks.add(best);
      final bestPath = best['path'] as JsonMap;
      usualPicked |= bestPath['usual'] == true;
      usedTags.add(primaryTag(bestPath));
    }

    if (picks.isNotEmpty &&
        picks.every((pick) => pick['path']['kind'] == 'degree')) {
      final vocational = pool.indexWhere(
        (pick) =>
            pick['path']['kind'] != 'degree' && pick['path']['usual'] != true,
      );
      if (vocational >= 0) {
        final replacement = pool.removeAt(vocational);
        pool.add(picks.removeLast());
        picks.add(replacement);
        pool.sort(compare);
      }
    }

    final unusual = pool.where((pick) => pick['path']['usual'] != true);
    final distinct = unusual.where(
      (pick) => !usedTags.contains(primaryTag(pick['path'] as JsonMap)),
    );
    return (picks: picks, wild: distinct.firstOrNull ?? unusual.firstOrNull);
  }

  List<JsonMap> evaluateAll(JsonMap profile, JsonMap? path) => [
    for (final scheme in _schemes) _evaluate(scheme, profile, path),
  ];

  Plan makePlan(JsonMap path, JsonMap profile, [List<JsonMap>? evals]) {
    final weeks = <List<JsonMap>>[[], [], [], []];
    var step = 0;
    void add(int week, JsonMap text) {
      weeks[week].add({'id': 't${++step}', 'text': text});
    }

    final name = path['name'] as JsonMap;
    final subject = path['subject'] as JsonMap;
    final englishName = (name['en'] as String).toLowerCase();
    add(
      0,
      l(
        "${name['ta']} வேலை பற்றி DIKSHA-வில் ஒரு சிறு பாடம் பார்",
        'Watch a short DIKSHA lesson about the work of a $englishName',
      ),
    );
    add(0, l('இன்னும் இரண்டு கதைகள் கேள்', 'Listen to two more stories'));
    add(
      1,
      l(
        "தினமும் 20 நிமிடம் ${subject['ta']} பயிற்சி செய் (DIKSHA)",
        "Practise ${subject['en']} for 20 minutes a day (DIKSHA)",
      ),
    );
    final missing = _relevantMissing(evals ?? evaluateAll(profile, path));
    for (final (index, document) in missing.indexed) {
      add(index < 2 ? 1 : 2, _documentTasks[document] as JsonMap);
    }
    add(2, path['visit'] as JsonMap);

    final schoolClass = profile['cls'] as int? ?? 10;
    final group = path['group'] as JsonMap?;
    if (schoolClass <= 10 && path['after'] == 12 && group != null) {
      add(
        3,
        l(
          "பெற்றோர், ஆசிரியருடன் பேசி 11ஆம் வகுப்பில் ${group['ta']} பிரிவைத் தேர்வு செய்",
          "Decide with your parents and teacher: ${group['en']} group in Class 11",
        ),
      );
    } else if (schoolClass <= 10 && path['after'] == 10) {
      add(
        3,
        l(
          'பெற்றோருடன் பேசி 10-க்குப் பின் விண்ணப்பிக்கும் இடங்களின் பட்டியல் தயார் செய்',
          'Make a list of the ITIs or polytechnics to apply to, with your parents',
        ),
      );
    } else {
      add(
        3,
        l(
          'பெற்றோர், ஆசிரியருடன் பேசி விண்ணப்பிக்கும் கல்லூரிகளைத் தேர்வு செய்',
          'Choose the colleges to apply to, with your parents and teacher',
        ),
      );
    }
    return weeks;
  }

  List<JsonMap> upcomingDates(JsonMap path, JsonMap profile) {
    final schoolClass = profile['cls'] as int? ?? 10;
    return [
      if (schoolClass == 10) _class10Exam,
      if (schoolClass <= 10)
        path['after'] == 10 ? _after10Application : _chooseClass11Group
      else if (schoolClass <= 12)
        _after12Application
      else
        _scholarshipApplication,
    ];
  }

  Plan reroute(Plan plan, Set<String> done) {
    final week = plan.indexWhere(
      (tasks) => tasks.any((task) => !done.contains(task['id'])),
    );
    if (week < 0 || week + 1 >= plan.length) return plan;

    final revised = [...plan];
    revised[week] = plan[week]
        .where((task) => done.contains(task['id']))
        .toList();
    revised[week + 1] = [
      ...plan[week].where((task) => !done.contains(task['id'])),
      ...plan[week + 1],
    ];
    return revised;
  }

  JsonMap progressOf(
    Map<String, String> answers,
    String? pathId,
    Plan? plan,
    Set<String> done,
    JsonMap profile,
  ) {
    final path = pathById[pathId];
    final missing = _relevantMissing(evaluateAll(profile, path));
    final tasks = plan?.expand((week) => week).toList() ?? const <JsonMap>[];
    final open = tasks.where((task) => !done.contains(task['id'])).firstOrNull;
    final answered = questions.every(
      (question) => answers[question['id']]?.isNotEmpty ?? false,
    );
    final step = !answered
        ? 'discover'
        : path == null
        ? 'paths'
        : 'plan';
    final blocker = path == null
        ? 'no_path_yet'
        : switch (missing.firstOrNull) {
            null => null,
            'bank' => 'bank_account_aadhaar',
            'aadhaar' => 'aadhaar',
            final document => '${document}_certificate',
          };

    String completion(List<JsonMap> items) {
      final completed = items.where((item) => done.contains(item['id'])).length;
      return '$completed/${items.length}';
    }

    return {
      'step': step,
      'path': path?['id'],
      'plan_done': plan == null ? null : completion(tasks),
      'blocker': blocker,
      'weeks': plan?.map(completion).toList(),
      'next_task': open == null
          ? null
          : taskKind(open['id'] as String, tasks.length),
    };
  }
}

String taskKind(String id, int total) =>
    switch (int.tryParse(id.substring(1))) {
      1 => 'lesson',
      2 => 'stories',
      3 => 'practice',
      final int step when step == total => 'decide',
      final int step when step == total - 1 => 'visit',
      _ => 'documents',
    };

List<String> _relevantMissing(List<JsonMap> evaluations) {
  const documentOrder = ['bank', 'income', 'community', 'aadhaar'];
  final missing = evaluations
      .where(
        (evaluation) =>
            const {'yes', 'likely', 'later'}.contains(evaluation['status']),
      )
      .expand((evaluation) => evaluation['missing'] as List<String>)
      .toSet();
  return documentOrder.where(missing.contains).toList();
}

JsonMap _evaluate(JsonMap scheme, JsonMap profile, JsonMap? path) {
  final trace = [
    for (final check in (scheme['checks'] as List).cast<JsonMap>())
      {'c': check, 'r': _runCheck(check['code'] as String, profile, path)},
  ];
  final results = trace.map((item) => item['r']).toSet();
  final schoolClass = profile['cls'] as int?;
  final timing = schoolClass == null
      ? null
      : switch (scheme['when']) {
          '9-10' => schoolClass <= 10 ? 'now' : 'past',
          '11+' => schoolClass >= 11 ? 'now' : 'later',
          _ => schoolClass >= 13 ? 'now' : 'later',
        };

  final likely = results.contains('likely');
  String status;
  if (results.contains(false) || timing == 'past') {
    status = 'no';
  } else if (timing == null || results.contains(null)) {
    status = 'ask';
  } else if (results.contains('path')) {
    status = 'if';
  } else if (timing == 'later' || results.contains('future')) {
    status = 'later';
  } else {
    status = likely ? 'likely' : 'yes';
  }

  final documents = profile['docs'] as JsonMap?;
  return {
    'scheme': scheme,
    's': scheme,
    'status': status,
    'trace': trace,
    'timing': timing,
    'likely': likely,
    'missing': [
      for (final document in (scheme['docs'] as List).cast<String>())
        if (documents?[document] != true) document,
    ],
  };
}

Object? _runCheck(String code, JsonMap profile, JsonMap? path) {
  bool? matches(String field, Set<String> values) {
    final value = profile[field];
    return value == null ? null : values.contains(value);
  }

  final schoolClass = profile['cls'] as int?;
  Object? schoolEligible(Set<String> types) {
    final school = profile['school'];
    final since6 = profile['since6'];
    if (school == null || since6 == null) return null;
    if (!types.contains(school) || since6 != true) return false;
    return schoolClass != null && schoolClass < 12 ? 'future' : true;
  }

  const incomeCeilings = {
    'lt1': 1,
    '1to2.5': 2.5,
    '2.5to4.5': 4.5,
    '4.5to8': 8,
    'gt8': 99,
  };
  bool? incomeAtMost(num amount) {
    final income = profile['income'];
    return income == null || income == 'unknown'
        ? null
        : (incomeCeilings[income] ?? double.infinity) <= amount;
  }

  final community = profile['community'];
  return switch (code) {
    'gender in [girl, third]' => matches('gender', {'girl', 'third'}),
    'gender in [boy, third]' => matches('gender', {'boy', 'third'}),
    'gender == girl' => matches('gender', {'girl'}),
    'medium == tamil' => matches('medium', {'tamil'}),
    'school in [govt, aided] && since_class6' => schoolEligible({
      'govt',
      'aided',
    }),
    'school == govt && since_class6' => schoolEligible({'govt'}),
    'school == govt' => matches('school', {'govt'}),
    'course.professional' => path == null ? 'path' : path['prof'],
    'first_graduate == true' =>
      profile['firstGen'] is bool ? profile['firstGen'] : null,
    'course == engineering (single-window counselling)' =>
      path == null ? 'path' : path['id'] == 'engineering',
    'class12_percentile > 80' =>
      schoolClass != null && schoolClass < 12
          ? 'future'
          : profile['top20'] is bool
          ? profile['top20']
          : null,
    'family_income <= 4.5 lakh' => incomeAtMost(4.5),
    'family_income <= 8 lakh' => incomeAtMost(8),
    'family_income <= 2.5 lakh' => incomeAtMost(2.5),
    'course.kind == degree (regular)' =>
      path == null ? 'path' : path['kind'] == 'degree',
    'course.aicte_technical && first_year' =>
      path == null ? 'path' : path['tech'],
    'community in OBC/DNT' => switch (community) {
      null || 'NA' => null,
      'DNC' => true,
      'BC' || 'MBC' => 'likely',
      _ => false,
    },
    'community == SC' =>
      community == null || community == 'NA' ? null : community == 'SC',
    'community == ST' =>
      community == null || community == 'NA' ? null : community == 'ST',
    _ => throw StateError('Unknown eligibility check $code'),
  };
}
