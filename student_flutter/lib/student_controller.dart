import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'engine.dart';

const _demoPhone = '9876543210';
const _protectedFamily = '1234567890';
const _protectedFamilyName = 'Ranjan';
const _stateKey = 'openpath.native.v1';
const _limitPcmBytes = 24 * 16000 * 2;

bool _isProtectedFamily(String? phone) => phone == _protectedFamily;
const _sampleAnswers = {
  'home': 'accounts',
  'school': 'science',
  'style': 'help',
};
final _random = Random.secure();

String _id() => List.generate(
  20,
  (_) => _random.nextInt(256),
).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

String? _phone(String phone) {
  var digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length == 12 && digits.startsWith('91')) {
    digits = digits.substring(2);
  }
  return digits.length == 10 ? digits : null;
}

String _pinDigest(String id, List<String> pin) =>
    sha256.convert(utf8.encode('$id:${pin.join(',')}')).toString();

class FamilyRecord {
  const FamilyRecord(this.phone, this.name, {this.serverId, this.token});

  final String phone;
  final String name;
  final String? serverId;
  final String? token;

  JsonMap toJson() => {
    'phone': phone,
    'name': name,
    if (serverId != null) 'serverId': serverId,
    if (token != null) 'token': token,
  };
}

class FamilyAccount {
  const FamilyAccount(this.id, this.name, this.token);

  final String id;
  final String name;
  final String token;
}

class StudentRecord {
  StudentRecord({
    required this.id,
    required this.name,
    required this.roll,
    required this.familyPhone,
    required this.role,
    required this._pinHash,
    required JsonMap details,
  }) : _profile = details;

  factory StudentRecord.fromJson(JsonMap value) {
    final student = StudentRecord(
      id: value['id'] as String,
      name: value['name'] as String,
      roll: value['roll'] as String,
      familyPhone: value['family'] as String,
      role: Map<String, dynamic>.from(value['role'] as Map),
      pinHash: value['pinHash'] as String,
      details: Map<String, dynamic>.from(value['profile'] as Map),
    );
    student._answers = Map<String, String>.from(value['answers'] as Map? ?? {});
    student._pathId = value['pathId'] as String?;
    student._plan = (value['plan'] as List? ?? const []).map((week) {
      return (week as List)
          .map((task) => Map<String, dynamic>.from(task as Map))
          .toList();
    }).toList();
    student._done = Set<String>.from(value['done'] as List? ?? const []);
    final photo = value['photo'] as String?;
    student._photoBytes = photo == null ? null : base64Decode(photo);
    student._lastProgress = value['lastProgress'] as String?;
    return student;
  }

  final String id;
  final String name;
  final String roll;
  final String familyPhone;
  final JsonMap role;
  final String _pinHash;
  JsonMap _profile;
  Map<String, String> _answers = {};
  String? _pathId;
  Plan _plan = [];
  Set<String> _done = {};
  Uint8List? _photoBytes;
  String? _lastProgress;

  Uint8List? get photoBytes => _photoBytes;

  JsonMap toJson() => {
    'id': id,
    'name': name,
    'roll': roll,
    'family': familyPhone,
    'role': role,
    'pinHash': _pinHash,
    'profile': _profile,
    'answers': _answers,
    'pathId': _pathId,
    'plan': _plan,
    'done': _done.toList(),
    'photo': _photoBytes == null ? null : base64Encode(_photoBytes!),
    'lastProgress': _lastProgress,
  };
}

class VoiceResponse {
  const VoiceResponse(this.transcript, this.optionId, this.simulated);

  final String transcript;
  final String? optionId;
  final bool simulated;
}

class StudentController extends ChangeNotifier {
  StudentController._(this.engine, this._prefs, this._api);

  static Future<StudentController> load(
    OpenPathEngine engine, {
    String apiUrl = const String.fromEnvironment('OPENPATH_API_URL'),
  }) async {
    final prefs = SharedPreferencesAsync();
    final controller = StudentController._(
      engine,
      prefs,
      _DemoApi.fromUrl(apiUrl),
    );
    controller._seed();
    final saved = await prefs.getString(_stateKey);
    if (saved != null) controller._restore(saved);
    if (controller._enqueueProtectedSnapshots()) {
      await controller._save();
    }
    if (controller._api != null) {
      controller._timer = Timer.periodic(const Duration(seconds: 15), (_) {
        unawaited(controller.flushProgress());
        if (controller._hasProtectedMembers &&
            controller._families[_protectedFamily]?.serverId == null) {
          unawaited(controller.refreshFamilyAccount(_protectedFamily));
        }
        if (controller._publicVoice == null) {
          unawaited(controller.refreshVoiceAvailability());
        }
      });
      if (controller._hasProtectedMembers ||
          controller._families[_protectedFamily]?.serverId != null) {
        unawaited(controller.refreshFamilyAccount(_protectedFamily));
      }
      unawaited(controller.flushProgress());
      unawaited(controller.refreshVoiceAvailability());
    }
    return controller;
  }

  final OpenPathEngine engine;
  final SharedPreferencesAsync _prefs;
  final _DemoApi? _api;
  final _families = <String, FamilyRecord>{};
  final _students = <String, StudentRecord>{};
  final _queue = <JsonMap>[];
  final _failedPins = <String, int>{};
  final _pinLockedUntil = <String, DateTime>{};
  String? _familyPhone;
  StudentRecord? _student;
  String _language = 'ta';
  ThemeMode _theme = ThemeMode.system;
  String _passcode = '';
  bool? _publicVoice;
  Future<void>? _checkingVoice;
  String? _error;
  Timer? _timer;
  Future<void> _writes = Future.value();
  Future<void>? _sending;
  bool _disposed = false;
  int _session = 0;
  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _recording;
  Completer<void>? _recordingClosed;
  BytesBuilder? _pcm;

  FamilyRecord? get family => _families[_familyPhone];
  List<StudentRecord> get familyStudents => _students.values
      .where((record) => record.familyPhone == _familyPhone)
      .toList();
  StudentRecord? get student => _student;
  Map<String, String> get answers =>
      Map.unmodifiable(_student?._answers ?? const {});
  JsonMap get profile => _student?._profile ?? blankProfile();
  String? get pathId => _student?._pathId;
  Plan get plan => _student?._plan ?? const [];
  Set<String> get done => Set.unmodifiable(_student?._done ?? const {});
  String get language => _language;
  ThemeMode get themeMode => _theme;
  String get passcode => _passcode;
  bool get publicVoice => _publicVoice == true;
  bool get voiceConfigured =>
      _api != null && (publicVoice || passcode.isNotEmpty);
  String? get error => _error;

  void _seed() {
    _families[_demoPhone] = const FamilyRecord(_demoPhone, 'Kavya’s family');
    _families.putIfAbsent(
      _protectedFamily,
      () => const FamilyRecord(_protectedFamily, _protectedFamilyName),
    );
    final kavya = StudentRecord(
      id: 'demo-kavya',
      name: 'Kavya',
      roll: '10B-07',
      familyPhone: _demoPhone,
      role: {'en': 'Student, Class 10', 'ta': 'மாணவி, வகுப்பு 10'},
      pinHash: _pinDigest('demo-kavya', ['sun', 'leaf', 'star']),
      details: kavyaProfile,
    );
    final anbu = StudentRecord(
      id: 'demo-anbu',
      name: 'Anbu',
      roll: '',
      familyPhone: _demoPhone,
      role: {'en': 'ITI student', 'ta': 'ஐடிஐ மாணவர்'},
      pinHash: _pinDigest('demo-anbu', ['fish', 'moon', 'flower']),
      details: blankProfile(),
    );
    _students.addAll({kavya.id: kavya, anbu.id: anbu});
  }

  void _restore(String data) {
    try {
      final json = jsonDecode(data) as JsonMap;
      final families = (json['families'] as List).map((value) {
        return FamilyRecord(
          value['phone'] as String,
          value['name'] as String,
          serverId: value['serverId'] as String?,
          token: value['token'] as String?,
        );
      }).toList();
      final students = (json['students'] as List)
          .map(
            (value) =>
                StudentRecord.fromJson(Map<String, dynamic>.from(value as Map)),
          )
          .toList();
      final queue = (json['queue'] as List)
          .map((value) => Map<String, dynamic>.from(value as Map))
          .toList();
      _families.addEntries(
        families.map((record) => MapEntry(record.phone, record)),
      );
      // The Ranjan family is a protected fixture, not demo data. Keep any cached
      // server account while forcing its display name.
      final protected = _families[_protectedFamily];
      _families[_protectedFamily] = FamilyRecord(
        _protectedFamily,
        _protectedFamilyName,
        serverId: protected?.serverId,
        token: protected?.token,
      );
      _students.addEntries(
        students.map((record) => MapEntry(record.id, record)),
      );
      _queue.addAll(queue);
      final remembered = json['family'] as String?;
      _familyPhone = _families.containsKey(remembered) ? remembered : null;
      _language = json['language'] == 'en' ? 'en' : 'ta';
      _theme = switch (json['theme']) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      _passcode = json['passcode'] as String? ?? '';
    } on Object {
      _error = 'storage';
    }
  }

  Future<void> _save() {
    final data = jsonEncode({
      'families': _families.values.map((family) => family.toJson()).toList(),
      'students': _students.values.map((student) => student.toJson()).toList(),
      'queue': _queue,
      'family': _familyPhone,
      'language': _language,
      'theme': _theme.name,
      'passcode': _passcode,
    });
    _writes = _writes.then((_) => _prefs.setString(_stateKey, data)).catchError(
      (Object _) {
        _error = 'storage';
        _notify();
      },
    );
    return _writes;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool _reject(String code) {
    _error = code;
    _notify();
    return false;
  }

  void _changed({bool progress = false}) {
    _error = null;
    if (progress) _enqueueProgress();
    final write = _save();
    if (progress) unawaited(write.then((_) => flushProgress()));
    _notify();
  }

  void _enqueueProgress() {
    final record = _student;
    if (record != null) _enqueueProgressFor(record);
  }

  bool _enqueueProgressFor(StudentRecord record, {bool force = false}) {
    if (_api == null || record.roll.isEmpty) return false;
    final projection = engine.progressOf(
      record._answers,
      record._pathId,
      record._pathId == null ? null : record._plan,
      record._done,
      record._profile,
    );
    final publicFields = <String, dynamic>{
      'student': record.roll,
      for (final field in [
        'step',
        'path',
        'plan_done',
        'blocker',
        'weeks',
        'next_task',
      ])
        field: projection[field],
      if (!record.id.startsWith('demo-') && record.name.isNotEmpty)
        'name': record.name,
      if (_isProtectedFamily(record.familyPhone) &&
          _families[record.familyPhone]?.serverId != null)
        'family': _families[record.familyPhone]!.serverId,
    };
    final comparable = jsonEncode(publicFields);
    if (!force && record._lastProgress == comparable) return false;
    record._lastProgress = comparable;
    _queue.add({
      'event_id': _id(),
      'ts': DateTime.now().toUtc().toIso8601String(),
      ...publicFields,
    });
    return true;
  }

  bool _enqueueProtectedSnapshots() {
    var queued = false;
    for (final record in _students.values) {
      if (_isProtectedFamily(record.familyPhone) && record.roll.isNotEmpty) {
        queued = _enqueueProgressFor(record, force: true) || queued;
      }
    }
    return queued;
  }

  Future<void> flushProgress() {
    if (_api == null || _queue.isEmpty || _disposed) return Future.value();
    return _sending ??= _flush().whenComplete(() => _sending = null);
  }

  Future<void> _flush() async {
    await _writes;
    while (_queue.isNotEmpty && !_disposed) {
      final batch = _queue.take(50).toList();
      final groups = <String?, List<JsonMap>>{};
      for (final event in batch) {
        final familyId = event['family'] as String?;
        groups.putIfAbsent(familyId, () => []).add(event);
      }
      var acknowledged = false;
      try {
        for (final entry in groups.entries) {
          final token = entry.key == null ? null : _familyToken(entry.key!);
          final confirmed = await _api!.sync(
            entry.value,
            familyToken: token,
          );
          if (confirmed.isNotEmpty) {
            _queue.removeWhere(
              (event) => confirmed.contains(event['event_id']),
            );
            acknowledged = true;
            await _save();
          }
        }
      } on Object {
        if (groups.keys.any((id) => id != null)) {
          unawaited(refreshFamilyAccount(_protectedFamily));
        }
        return; // Leave unacknowledged snapshots queued for the next attempt.
      }
      if (!acknowledged) return;
    }
  }

  String? _familyToken(String serverId) {
    for (final family in _families.values) {
      if (family.serverId == serverId) return family.token;
    }
    return null;
  }

  bool get _hasProtectedMembers => _students.values.any(
    (student) => _isProtectedFamily(student.familyPhone),
  );

  Future<bool> openFamily(String phone) async {
    final normalized = _phone(phone);
    if (normalized == null) return _reject('phone');
    if (!_families.containsKey(normalized)) return _reject('family_missing');
    _familyPhone = normalized;
    _changed();
    if (_isProtectedFamily(normalized) && _api != null) {
      unawaited(refreshFamilyAccount(normalized));
    }
    return true;
  }

  void openDemoFamily() {
    _familyPhone = _demoPhone;
    _changed();
  }

  bool createFamily(String phone, String name) {
    final normalized = _phone(phone);
    if (normalized == null) return _reject('phone');
    if (_families.containsKey(normalized)) return _reject('family_exists');
    _families[normalized] = FamilyRecord(normalized, name.trim());
    _familyPhone = normalized;
    _changed();
    return true;
  }

  Future<bool> refreshFamilyAccount(String phone) async {
    final normalized = _phone(phone);
    final api = _api;
    if (normalized == null || api == null) return false;
    final existing = _families[normalized];
    if (existing == null) return false;
    try {
      final account = await api.familyLogin(normalized);
      if (account == null) return false;
      _families[normalized] = FamilyRecord(
        normalized,
        account.name,
        serverId: account.id,
        token: account.token,
      );
      _enqueueProtectedSnapshots();
      await _save();
      unawaited(flushProgress());
      _notify();
      return true;
    } on Object {
      return false; // Offline or a sleeping server: the local family still works.
    }
  }

  void switchFamily() {
    _endSession();
    _familyPhone = null;
    _changed();
  }

  bool unlockStudent(String id, List<String> pin) {
    final record = _students[id];
    if (record == null || record.familyPhone != _familyPhone) {
      return _reject('profile_missing');
    }
    final expiry = _pinLockedUntil[id];
    if (expiry != null && DateTime.now().isBefore(expiry)) {
      return _reject('pin_locked');
    }
    if (_pinDigest(id, pin) != record._pinHash) {
      final failed = (_failedPins[id] ?? 0) + 1;
      if (failed >= 4) {
        _failedPins[id] = 0;
        _pinLockedUntil[id] = DateTime.now().add(const Duration(seconds: 30));
        return _reject('pin_locked');
      }
      _failedPins[id] = failed;
      return _reject('pin');
    }
    _failedPins.remove(id);
    _pinLockedUntil.remove(id);
    _session++;
    _student = record;
    _changed(progress: record._answers.isNotEmpty);
    return true;
  }

  bool hasLocalStudentRoll(String roll) =>
      _students.values.any((student) => student.roll == roll);

  bool registerStudent(
    String roll,
    String name,
    List<String> pin,
    JsonMap details,
  ) {
    final family = _familyPhone;
    if (family == null || pin.length != 3) return _reject('profile_missing');
    final number = int.tryParse(
      roll.trim().toUpperCase().replaceFirst('10B-', ''),
    );
    if (number == null || number < 26 || number > 99) return _reject('roll');
    final fullRoll = '10B-$number';
    if (hasLocalStudentRoll(fullRoll)) return _reject('roll_exists');
    final cleanName = name.trim();
    if (cleanName.runes.length > 24 ||
        RegExp(r'[\x00-\x1f<>&{}\[\]\\]').hasMatch(cleanName)) {
      return _reject('name');
    }
    final id = _id();
    final record = StudentRecord(
      id: id,
      name: cleanName,
      roll: fullRoll,
      familyPhone: family,
      role: {'en': 'Student, Class 10-B', 'ta': 'மாணவர், வகுப்பு 10-B'},
      pinHash: _pinDigest(id, pin),
      details: details,
    );
    _students[id] = record;
    return unlockStudent(id, pin);
  }

  void _endSession() {
    _session++;
    _student = null;
    unawaited(cancelVoice());
  }

  void lock() {
    _endSession();
    _changed();
  }

  void answer(String questionId, String optionId) {
    final record = _student;
    if (record == null) return;
    final question = engine.questions
        .where((q) => q['id'] == questionId)
        .firstOrNull;
    if (question == null ||
        !(question['opts'] as List).any((option) => option['id'] == optionId)) {
      return;
    }
    record._answers[questionId] = optionId;
    _changed(progress: true);
  }

  void useSampleAnswers() {
    if (_student?.id != 'demo-kavya') return;
    _student!._answers = Map.of(_sampleAnswers);
    _student!._profile = kavyaProfile;
    _changed(progress: true);
  }

  void resetAnswers() {
    final record = _student;
    if (record == null) return;
    record._answers.clear();
    record._pathId = null;
    record._plan = [];
    record._done.clear();
    _changed(progress: true);
  }

  void updateProfile(JsonMap value) {
    final record = _student;
    if (record == null) return;
    final previousProfile = record._profile;
    record._profile = value;
    final selected = engine.pathById[record._pathId];
    if (selected != null) {
      final updated = engine.makePlan(selected, value);
      final previous = engine.makePlan(selected, previousProfile);
      // Compare the generated plans so rescheduled weeks survive routine saves.
      if (record._plan.isEmpty || jsonEncode(updated) != jsonEncode(previous)) {
        final completed = record._plan
            .expand((week) => week)
            .where((task) => record._done.contains(task['id']))
            .map((task) => jsonEncode(task['text']))
            .toSet();
        record._plan = updated;
        record._done = updated
            .expand((week) => week)
            .where((task) => completed.contains(jsonEncode(task['text'])))
            .map((task) => task['id'] as String)
            .toSet();
      }
    }
    _changed(progress: answers.isNotEmpty);
  }

  void choosePath(String id) {
    final record = _student;
    final next = engine.pathById[id];
    if (record == null || next == null || record._pathId == id) return;
    record._pathId = id;
    record._plan = engine.makePlan(next, profile);
    record._done.clear();
    _changed(progress: true);
  }

  void setTask(String taskId, bool completed) {
    final record = _student;
    if (record == null ||
        !plan.expand((week) => week).any((task) => task['id'] == taskId)) {
      return;
    }
    if (completed) {
      record._done.add(taskId);
    } else {
      record._done.remove(taskId);
    }
    _changed(progress: true);
  }

  void moveMissedTasks() {
    final record = _student;
    if (record == null || record._plan.isEmpty) return;
    record._plan = engine.reroute(record._plan, record._done);
    _changed(progress: true);
  }

  void setLanguage(String value) {
    _language = value == 'en' ? 'en' : 'ta';
    _changed();
  }

  void setDarkMode(bool dark) {
    _theme = dark ? ThemeMode.dark : ThemeMode.light;
    _changed();
  }

  void setPasscode(String value) {
    _passcode = value.trim();
    _changed();
  }

  Future<void> refreshVoiceAvailability() {
    final api = _api;
    if (api == null || _disposed) return Future.value();
    return _checkingVoice ??= _checkVoiceAvailability(api).whenComplete(() {
      _checkingVoice = null;
    });
  }

  Future<void> _checkVoiceAvailability(_DemoApi api) async {
    try {
      final publicVoice = await api.voiceIsPublic();
      if (_disposed || _publicVoice == publicVoice) return;
      _publicVoice = publicVoice;
      _notify();
    } on Object {
      // Keep the last known setting if the server is unreachable.
    }
  }

  Future<void> pickPhoto() async {
    final record = _student;
    final session = _session;
    if (record == null) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 82,
        requestFullMetadata: false,
      );
      if (picked == null || _session != session) return;
      if (await picked.length() > 512 * 1024) {
        if (_session == session) _reject('photo');
        return;
      }
      final bytes = await picked.readAsBytes();
      if (_session != session) return;
      record._photoBytes = bytes;
      _changed();
    } on Object {
      if (_session == session) _reject('photo');
    }
  }

  void removePhoto() {
    _student?._photoBytes = null;
    _changed();
  }

  Future<bool> startVoice() async {
    if (!voiceConfigured || student == null || _recording != null) {
      return _reject('voice_config');
    }
    final session = _session;
    final recorder = _recorder ??= AudioRecorder();
    try {
      if (!await recorder.hasPermission()) return _reject('voice_permission');
      if (_session != session || _disposed) return false;
      final stream = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      if (_session != session || _disposed) {
        await recorder.cancel();
        return false;
      }
      final pcm = _pcm = BytesBuilder(copy: false);
      final closed = _recordingClosed = Completer<void>();
      _recording = stream.listen((chunk) {
        final available = _limitPcmBytes - pcm.length;
        if (available > 0) {
          pcm.add(chunk.sublist(0, min(available, chunk.length)));
        }
      }, onDone: closed.complete);
      return true;
    } on Object {
      if (_session == session) _reject('voice');
      return false;
    }
  }

  Future<VoiceResponse?> stopVoice(String questionId) async {
    final session = _session;
    final recording = _recording;
    final pcm = _pcm;
    if (recording == null || pcm == null) return null;
    _recording = null;
    _pcm = null;
    try {
      await _recorder!.stop();
      await _recordingClosed?.future.timeout(const Duration(seconds: 1));
      if (_session != session) return null;
      if (pcm.length < 12000) {
        _reject('voice_short');
        return null;
      }
      final result = await _api!.talk(
        questionId,
        _wave(pcm.takeBytes()),
        publicVoice ? '' : passcode,
      );
      return _session == session ? result : null;
    } on Object {
      if (_session == session) {
        _reject('voice');
        unawaited(refreshVoiceAvailability());
      }
      return null;
    } finally {
      _recordingClosed = null;
      await recording.cancel();
    }
  }

  Future<void> cancelVoice() async {
    final recording = _recording;
    _recording = null;
    _pcm = null;
    _recordingClosed = null;
    if (recording == null) return;
    try {
      await _recorder?.cancel();
    } finally {
      await recording.cancel();
    }
  }

  Future<void> resetDemo() async {
    final keepProtectedFamily = _isProtectedFamily(_familyPhone);
    final protectedFamilies = _families.entries
        .where((entry) => _isProtectedFamily(entry.key))
        .toList();
    final protectedStudents = _students.entries
        .where((entry) => _isProtectedFamily(entry.value.familyPhone))
        .toList();
    final protectedRolls = protectedStudents
        .map((entry) => entry.value.roll)
        .where((roll) => roll.isNotEmpty)
        .toSet();

    _endSession();
    _families
      ..clear()
      ..addEntries(protectedFamilies);
    _students
      ..clear()
      ..addEntries(protectedStudents);
    _queue.removeWhere((event) => !protectedRolls.contains(event['student']));
    _failedPins.clear();
    _pinLockedUntil.clear();
    _seed();
    _familyPhone = keepProtectedFamily ? _protectedFamily : null;
    _error = null;
    // Keep the server's protected rows marked even after a local reset.
    _enqueueProtectedSnapshots();
    await _save();
    unawaited(flushProgress());
    if (_api != null && _hasProtectedMembers) {
      unawaited(refreshFamilyAccount(_protectedFamily));
    }
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    final recorder = _recorder;
    unawaited(cancelVoice().whenComplete(() => recorder?.dispose()));
    _api?.close();
    super.dispose();
  }
}

Uint8List _wave(Uint8List pcm) {
  final header = ByteData(44);
  void label(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      header.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  label(0, 'RIFF');
  header.setUint32(4, 36 + pcm.length, Endian.little);
  label(8, 'WAVE');
  label(12, 'fmt ');
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little); // PCM
  header.setUint16(22, 1, Endian.little); // Mono
  header.setUint32(24, 16000, Endian.little);
  header.setUint32(28, 32000, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  label(36, 'data');
  header.setUint32(40, pcm.length, Endian.little);
  return Uint8List.fromList([...header.buffer.asUint8List(), ...pcm]);
}

class _DemoApi {
  _DemoApi(this.origin);

  static _DemoApi? fromUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        !['http', 'https'].contains(uri.scheme)) {
      return null;
    }
    return _DemoApi(uri);
  }

  final Uri origin;
  final _client = http.Client();

  Future<bool> voiceIsPublic() async {
    final response = await _client
        .get(origin.resolve('/api/health'))
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) throw StateError('Health check failed');
    final payload = jsonDecode(utf8.decode(response.bodyBytes)) as JsonMap;
    return payload['public_voice'] == true;
  }

  Future<Set<String>> sync(
    List<JsonMap> events, {
    String? familyToken,
  }) async {
    final headers = {'Content-Type': 'application/json'};
    if (familyToken != null) headers['X-Family-Token'] = familyToken;
    final response = await _client
        .post(
          origin.resolve('/api/sync'),
          headers: headers,
          body: jsonEncode({'events': events}),
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) throw StateError('Progress upload failed');
    final payload = jsonDecode(utf8.decode(response.bodyBytes)) as JsonMap;
    final attempted = events.map((event) => event['event_id']).toSet();
    return [
      ...(payload['accepted'] as List),
      ...(payload['duplicates'] as List),
    ].whereType<String>().where(attempted.contains).toSet();
  }

  Future<FamilyAccount?> familyLogin(String phone) async {
    final response = await _client
        .post(
          origin.resolve('/api/family/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'phone': phone}),
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw StateError('Family sign-in failed');
    }
    final payload = jsonDecode(utf8.decode(response.bodyBytes)) as JsonMap;
    final id = payload['id'];
    final name = payload['name'];
    final token = payload['token'];
    if (id is! String || name is! String || token is! String) {
      throw StateError('Bad family account response');
    }
    return FamilyAccount(id, name, token);
  }

  Future<VoiceResponse> talk(
    String questionId,
    Uint8List wav,
    String passcode,
  ) async {
    final request = http.MultipartRequest('POST', origin.resolve('/api/talk'))
      ..fields['question_id'] = questionId
      ..files.add(
        http.MultipartFile.fromBytes('audio', wav, filename: 'answer.wav'),
      );
    if (passcode.isNotEmpty) request.headers['X-Demo-Passcode'] = passcode;
    final stream = await _client
        .send(request)
        .timeout(const Duration(seconds: 22));
    final response = await http.Response.fromStream(stream)
        .timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) throw StateError('Voice request failed');
    final body = jsonDecode(utf8.decode(response.bodyBytes)) as JsonMap;
    return VoiceResponse(
      body['transcript'] as String? ?? '',
      (body['suggestion'] as Map?)?['option_id'] as String?,
      body['fake'] == true,
    );
  }

  void close() => _client.close();
}
