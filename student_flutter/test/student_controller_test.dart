import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// The platform interface supplies the fake for SharedPreferencesAsync.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:openpath_student/engine.dart';
import 'package:openpath_student/student_controller.dart';

void main() {
  final engine = OpenPathEngine.fromJson(
    File('assets/questions.json').readAsStringSync(),
    File('assets/paths.json').readAsStringSync(),
    File('assets/prompts.json').readAsStringSync(),
  );

  test('enables public voice without a saved passcode', () async {
    final original = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = original);

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var health = <String, Object?>{'ok': true, 'public_voice': true};
    var healthChecks = 0;
    server.listen((request) async {
      if (request.uri.path == '/api/health') {
        healthChecks++;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(health));
      } else {
        request.response.statusCode = HttpStatus.notFound;
      }
      await request.response.close();
    });

    final controller = await StudentController.load(
      engine,
      apiUrl: 'http://127.0.0.1:${server.port}',
    );
    addTearDown(controller.dispose);
    await controller.refreshVoiceAvailability();
    expect(healthChecks, 1);
    expect(controller.publicVoice, isTrue);
    expect(controller.voiceConfigured, isTrue);
    expect(controller.passcode, isEmpty);

    health = {'ok': true};
    await controller.refreshVoiceAvailability();
    expect(controller.publicVoice, isFalse);
    expect(controller.voiceConfigured, isFalse);
    controller.setPasscode('246810');
    expect(controller.voiceConfigured, isTrue);
  });

  test(
    'keeps rescheduled weeks until profile changes affect the plan',
    () async {
      final original = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = original);
      final controller = await StudentController.load(engine, apiUrl: '');
      addTearDown(controller.dispose);
      controller.openDemoFamily();
      expect(
        controller.unlockStudent('demo-kavya', ['sun', 'leaf', 'star']),
        isTrue,
      );
      controller.choosePath('labtech');

      final weekOne = controller.plan.first;
      final firstTaskId = weekOne.first['id'] as String;
      final movedTaskId = weekOne.last['id'];
      final visit = controller.plan[2].last;
      controller.setTask(firstTaskId, true);
      controller.setTask(visit['id'] as String, true);
      controller.moveMissedTasks();
      expect(controller.plan[1].first['id'], movedTaskId);
      final rescheduled = jsonEncode(controller.plan);
      final completion = controller.done;

      controller.updateProfile(kavyaProfile);
      expect(jsonEncode(controller.plan), rescheduled);
      expect(controller.done, completion);

      final profile = kavyaProfile..['top20'] = true;
      controller.updateProfile(profile);
      expect(controller.profile['top20'], isTrue);
      expect(jsonEncode(controller.plan), rescheduled);

      final profileWithBank = {
        ...profile,
        'docs': {...profile['docs'] as JsonMap, 'bank': true},
      };
      controller.updateProfile(profileWithBank);
      expect(
        controller.plan,
        engine.makePlan(engine.pathById['labtech']!, profileWithBank),
      );
      final updatedVisit = controller.plan[2].last;
      expect(updatedVisit['text'], visit['text']);
      expect(updatedVisit['id'], isNot(visit['id']));
      expect(controller.done, {firstTaskId, updatedVisit['id']});
    },
  );

  test(
    'retries and acknowledges only the shareable student progress',
    () async {
      const storeKey = 'openpath.native.v1';
      const studentId = 'private-id';
      const phone = '9876504321';
      const familyName = 'Private Family';
      const pin = ['sun', 'leaf', 'star'];
      final pinHash = sha256
          .convert(utf8.encode('$studentId:${pin.join(',')}'))
          .toString();
      final photo = base64Encode(utf8.encode('private photo bytes'));
      final source = jsonDecode(
        File('../tests/fixtures/student_journeys.v1.json').readAsStringSync(),
      ) as JsonMap;
      final journey = (source['cases'] as List).cast<JsonMap>().singleWhere(
        (caseData) => caseData['id'] == 'plan-with-document-blocker',
      );
      final input = journey['input'] as JsonMap;
      final expected = journey['expected']['shared_progress'] as JsonMap;
      final profile = input['profile'] as JsonMap;
      final pathId = input['selected_path'] as String;
      final original = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            storeKey: jsonEncode({
              'family': phone,
              'families': [
                {'phone': phone, 'name': familyName},
              ],
              'students': [
                {
                  'id': studentId,
                  'name': 'Synthetic Student',
                  'roll': '10B-26',
                  'family': phone,
                  'role': l('மாணவர்', 'Student'),
                  'pinHash': pinHash,
                  'profile': profile,
                  'photo': photo,
                  'answers': input['answers'],
                  'pathId': pathId,
                  'plan': engine.makePlan(engine.pathById[pathId]!, profile),
                  'done': input['completed_tasks'],
                },
              ],
              'queue': [],
            }),
          });
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = original);

      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final requests = <({String method, String path, JsonMap body})>[];
      server.listen((request) async {
        if (request.uri.path == '/api/health') {
          request.response.headers.contentType = ContentType.json;
          request.response.write('{"ok":true}');
          await request.response.close();
          return;
        }
        final body =
            jsonDecode(await utf8.decoder.bind(request).join()) as JsonMap;
        requests.add((
          method: request.method,
          path: request.uri.path,
          body: body,
        ));
        if (requests.length == 1) {
          request.response.statusCode = HttpStatus.serviceUnavailable;
        } else {
          final batch = body['events'] as List;
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            jsonEncode({
              'accepted': [],
              'duplicates': [batch.single['event_id']],
            }),
          );
        }
        await request.response.close();
      });

      final apiUrl = 'http://127.0.0.1:${server.port}';
      final preferences = SharedPreferencesAsync();
      Future<JsonMap> stored() async =>
          jsonDecode((await preferences.getString(storeKey))!) as JsonMap;

      final controller = await StudentController.load(engine, apiUrl: apiUrl);
      try {
        expect(controller.unlockStudent(studentId, pin), isTrue);
        expect(controller.family?.name, familyName);
        expect(controller.student?.photoBytes, base64Decode(photo));
        await controller.flushProgress();
        expect(requests, hasLength(1));
        final request = requests.single;
        expect(request.method, 'POST');
        expect(request.path, '/api/sync');
        final event = (request.body['events'] as List).cast<JsonMap>().single;
        expect(request.body.keys, ['events']);
        expect(event, {
          'event_id': matches(RegExp(r'^[0-9a-f]{40}$')),
          'ts': isA<String>(),
          'student': '10B-26',
          'name': 'Synthetic Student',
          ...expected,
        });
        expect(DateTime.parse(event['ts'] as String).isUtc, isTrue);
        expect((await stored())['queue'], [event]);
      } finally {
        controller.dispose();
      }

      final restarted = await StudentController.load(engine, apiUrl: apiUrl);
      addTearDown(restarted.dispose);
      await restarted.flushProgress();
      expect(requests, hasLength(2));
      expect(requests.last.method, requests.first.method);
      expect(requests.last.path, requests.first.path);
      expect(requests.last.body, requests.first.body);
      expect((await stored())['queue'], isEmpty);

      await restarted.flushProgress();
      expect(requests, hasLength(2));
    },
  );

  test('keeps the Ranjan family and its students across Reset demo', () async {
    final original = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = original);

    final controller = await StudentController.load(engine, apiUrl: '');
    addTearDown(controller.dispose);

    expect(await controller.openFamily('1234567890'), isTrue);
    expect(controller.family?.name, 'Ranjan');
    expect(
      controller.registerStudent('26', 'Ranjan Student', [
        'sun',
        'leaf',
        'star',
      ], kavyaProfile),
      isTrue,
    );
    final id = controller.student!.id;
    controller.answer('home', 'accounts');

    await controller.resetDemo();
    expect(controller.family?.name, 'Ranjan');
    expect(controller.student, isNull);
    expect(controller.familyStudents.any((student) => student.id == id), isTrue);

    // Switching away and resetting the demo still leaves the Ranjan family intact.
    controller.switchFamily();
    controller.openDemoFamily();
    await controller.resetDemo();
    expect(controller.family, isNull);
    expect(await controller.openFamily('1234567890'), isTrue);
    expect(controller.family?.name, 'Ranjan');
    expect(controller.familyStudents.any((student) => student.id == id), isTrue);
    expect(controller.unlockStudent(id, ['sun', 'leaf', 'star']), isTrue);
    expect(controller.answers['home'], 'accounts');
  });

  test('signs in Ranjan and sends family-linked progress with its token', () async {
    final original = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = original);

    const familyId = 'fam_5f1c9a7d3b2e4c6a8d0f1e2b';
    const token = 'ranjan-token';
    final syncs = <({String? token, JsonMap body})>[];
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      if (request.uri.path == '/api/health') {
        request.response.headers.contentType = ContentType.json;
        request.response.write('{"ok":true}');
      } else if (request.uri.path == '/api/family/login') {
        final body =
            jsonDecode(await utf8.decoder.bind(request).join()) as JsonMap;
        expect(body['phone'], '1234567890');
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({'id': familyId, 'name': 'Ranjan', 'token': token}),
        );
      } else if (request.uri.path == '/api/sync') {
        final body =
            jsonDecode(await utf8.decoder.bind(request).join()) as JsonMap;
        syncs.add((
          token: request.headers.value('x-family-token'),
          body: body,
        ));
        final batch = body['events'] as List;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'accepted': batch.map((event) => event['event_id']).toList(),
            'duplicates': [],
          }),
        );
      } else {
        request.response.statusCode = HttpStatus.notFound;
      }
      await request.response.close();
    });

    final controller = await StudentController.load(
      engine,
      apiUrl: 'http://127.0.0.1:${server.port}',
    );
    addTearDown(controller.dispose);
    await controller.openFamily('1234567890');
    expect(await controller.refreshFamilyAccount('1234567890'), isTrue);
    expect(controller.family?.serverId, familyId);
    expect(controller.family?.token, token);

    expect(
      controller.registerStudent('26', 'Ranjan Student', [
        'sun',
        'leaf',
        'star',
      ], kavyaProfile),
      isTrue,
    );
    controller.answer('home', 'accounts');
    await controller.flushProgress();

    expect(syncs, hasLength(1));
    expect(syncs.single.token, token);
    final event = (syncs.single.body['events'] as List).cast<JsonMap>().single;
    expect(event['student'], '10B-26');
    expect(event['family'], familyId);
  });
}
