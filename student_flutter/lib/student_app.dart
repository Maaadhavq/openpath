import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';

import 'engine.dart';
import 'student_controller.dart';

class StudentApp extends StatelessWidget {
  const StudentApp({super.key, required this.controller});

  final StudentController controller;

  ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final colors =
        ColorScheme.fromSeed(
          seedColor: const Color(0xff0e5e6f),
          brightness: brightness,
        ).copyWith(
          surface: dark ? const Color(0xff0c1011) : const Color(0xfffaf9f6),
          surfaceContainer: dark
              ? const Color(0xff151c1d)
              : const Color(0xffe8eff0),
          surfaceTint: Colors.transparent,
          onSurface: dark ? const Color(0xffedf0eb) : const Color(0xff1e2420),
          onSurfaceVariant: dark
              ? const Color(0xffbac3bc)
              : const Color(0xff47554e),
          primary: dark ? const Color(0xff5fc2cf) : const Color(0xff0e5e6f),
          onPrimary: dark ? const Color(0xff08262c) : Colors.white,
          secondaryContainer: dark
              ? const Color(0xff14373d)
              : const Color(0xffd9ecef),
          onSecondaryContainer: dark
              ? const Color(0xffb9edf1)
              : const Color(0xff14373d),
          tertiary: dark ? const Color(0xffefcd8b) : const Color(0xff7f5300),
          onTertiary: dark ? const Color(0xff3a2e12) : Colors.white,
          tertiaryContainer: dark
              ? const Color(0xff3a2e12)
              : const Color(0xfffbefd2),
          onTertiaryContainer: dark
              ? const Color(0xfffbefd2)
              : const Color(0xff3a2e12),
          outline: dark ? const Color(0xff69766e) : const Color(0xff68756c),
        );
    return ThemeData(
      colorScheme: colors,
      useMaterial3: true,
      fontFamily: 'Geist',
      fontFamilyFallback: const ['MuktaMalar'],
      scaffoldBackgroundColor: colors.surface,
      appBarTheme: AppBarTheme(backgroundColor: colors.surface, elevation: 0),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        modalBackgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surfaceContainer,
        height: 70,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
            fontFamilyFallback: const ['MuktaMalar'],
          ),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          minimumSize: const Size(0, 48),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          minimumSize: const Size(0, 48),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'OpenPath',
      locale: Locale(controller.language),
      supportedLocales: const [Locale('ta'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      themeMode: controller.themeMode,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: _StudentHome(controller: controller),
    ),
  );
}

class _StudentHome extends StatefulWidget {
  const _StudentHome({required this.controller});
  final StudentController controller;

  @override
  State<_StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<_StudentHome> {
  final _phone = TextEditingController();
  final _newPhone = TextEditingController();
  final _familyName = TextEditingController();
  final _roll = TextEditingController();
  final _name = TextEditingController();
  final _pin = <String>[];
  final _scroll = ScrollController();
  late final FlutterTts _tts = FlutterTts();
  late final AppLifecycleListener _lifecycle;
  (String, String)? _error;
  String? _registration;
  JsonMap? _registrationDetails;
  bool _recording = false;
  bool _voiceBusy = false;
  VoiceResponse? _voice;
  int _voiceRequest = 0;
  int _destination = 0;
  bool _skills = false;

  StudentController get c => widget.controller;
  String t(String ta, String en) => c.language == 'ta' ? ta : en;
  String localized(Object? value) => value is Map
      ? (value[c.language] ?? value['en'] ?? '').toString()
      : value?.toString() ?? '';
  ColorScheme get colors => Theme.of(context).colorScheme;
  OpenPathEngine get engine => c.engine;
  JsonMap? get currentPath => engine.pathById[c.pathId];

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(c.refreshVoiceAvailability()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _phone.dispose();
    _newPhone.dispose();
    _familyName.dispose();
    _roll.dispose();
    _name.dispose();
    _scroll.dispose();
    unawaited(_stopSpeaking());
    super.dispose();
  }

  void _scrollTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _navigate(int index) {
    _clearVoice();
    setState(() {
      _destination = index;
      _skills = false;
      _error = null;
    });
    _scrollTop();
  }

  void _clearVoice() {
    if (_recording || _voiceBusy) unawaited(c.cancelVoice());
    _recording = false;
    _voiceBusy = false;
    _voice = null;
    _voiceRequest++;
  }

  void _lock() {
    _clearVoice();
    c.lock();
    setState(() {
      _error = null;
      _pin.clear();
      _skills = false;
      _destination = 0;
    });
    _scrollTop();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (context, _) {
      final registering = c.student == null && _registration != null;
      final awayFromDiscover =
          c.student != null && (_destination != 0 || _skills);
      return PopScope<Object?>(
        canPop: !registering && !awayFromDiscover,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (registering) {
            _backRegistration();
          } else if (awayFromDiscover) {
            _navigate(0);
          }
        },
        child: _buildHome(),
      );
    },
  );

  Widget _buildHome() {
    final active = c.student;
    final nav = [
      (t('தேடு', 'Discover'), Icons.explore_outlined, Icons.explore),
      (t('பாதைகள்', 'Paths'), Icons.alt_route_outlined, Icons.alt_route),
      (
        t('திட்டம்', 'Plan'),
        Icons.calendar_today_outlined,
        Icons.calendar_month,
      ),
      (
        t('உதவி', 'Support'),
        Icons.volunteer_activism_outlined,
        Icons.volunteer_activism,
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/brand/openpath.png',
              width: 28,
              height: 28,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 8),
            const Text(
              'OpenPath',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: t('அமைப்புகள்', 'Settings'),
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          if (active != null)
            IconButton(
              tooltip: t('பூட்டு', 'Lock profile'),
              onPressed: _lock,
              icon: const Icon(Icons.lock_outline),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: active == null,
        child: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: active == null
                    ? _entry()
                    : switch (_destination) {
                        1 => _paths(),
                        2 => _plan(),
                        3 => _support(),
                        4 => _profile(active),
                        _ => _skills ? _skillScreen() : _discover(),
                      },
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: active == null
          ? null
          : NavigationBar(
              selectedIndex: _destination,
              onDestinationSelected: _navigate,
              destinations: [
                for (final (label, icon, selected) in nav)
                  NavigationDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selected),
                    label: label,
                  ),
                NavigationDestination(
                  key: const ValueKey('profile-destination'),
                  icon: _avatar(active, radius: 13, showPhoto: true),
                  label: _studentName(active),
                  tooltip: t(
                    '${_studentName(active)} · சுயவிவரம்',
                    '${_studentName(active)} · Profile',
                  ),
                ),
              ],
            ),
    );
  }

  Widget _heading(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      label,
      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        fontFamilyFallback: const ['AnekTamil', 'MuktaMalar'],
      ),
    ),
  );

  Widget _subheading(String label) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 6),
    child: Text(
      label,
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.w600),
    ),
  );

  Widget _note(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      label,
      style: TextStyle(color: colors.onSurfaceVariant, fontSize: 15),
    ),
  );

  Widget _message(String label) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Semantics(
      liveRegion: true,
      child: Text(label, style: TextStyle(color: colors.error)),
    ),
  );

  Widget _action(String label, VoidCallback onPressed) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: FilledButton(onPressed: onPressed, child: Text(label)),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool phone = false,
    bool numeric = false,
    int? maxLength,
    VoidCallback? submit,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      keyboardType: phone
          ? TextInputType.phone
          : numeric
          ? TextInputType.number
          : TextInputType.text,
      inputFormatters: numeric
          ? [FilteringTextInputFormatter.digitsOnly]
          : null,
      maxLength: maxLength,
      decoration: InputDecoration(labelText: label, counterText: ''),
      onSubmitted: submit == null ? null : (_) => submit(),
    ),
  );

  List<Widget> _entry() {
    final family = c.family;
    if (family == null) return _familyEntry();
    if (_registration != null) return _registrationScreen();
    final masked = family.phone.length >= 4
        ? '•••••• ${family.phone.substring(family.phone.length - 4)}'
        : '';
    final title = family.phone == '9876543210'
        ? t('காவ்யாவின் குடும்பம்', 'Kavya’s family')
        : family.name.isEmpty
        ? t('குடும்பம்', 'Family')
        : t('${family.name} குடும்பம்', 'The ${family.name} family');
    return [
      _heading(title),
      _note(
        '${t('யார் பயன்படுத்துகிறார்கள்?', 'Who’s using the phone?')} $masked',
      ),
      for (final student in c.familyStudents)
        ListTile(
          leading: _avatar(student),
          title: Text(_studentName(student)),
          subtitle: Text(localized(student.role)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _openPin(student),
        ),
      ListTile(
        leading: const Icon(Icons.person_add_outlined),
        title: Text(t('மாணவரைச் சேர்', 'Add a student')),
        onTap: () => setState(() {
          _registration = 'roll';
          _roll.clear();
          _name.clear();
          _pin.clear();
          _error = null;
        }),
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: () {
          c.switchFamily();
          setState(() {
            _phone.clear();
            _error = null;
          });
        },
        child: Text(t('வேறு குடும்பம்', 'Switch family')),
      ),
    ];
  }

  Future<void> _openFamily() async {
    FocusScope.of(context).unfocus();
    final ok = await c.openFamily(_phone.text);
    if (!mounted) return;
    setState(() {
      _error = ok
          ? null
          : (
              'இந்த எண்ணில் குடும்பம் கிடைக்கவில்லை. எண்ணைச் சரிபார் அல்லது புதிய குடும்பத்தைச் சேர்.',
              'No family found for this number. Check the number or add a family.',
            );
    });
  }

  Future<void> _createFamily() async {
    FocusScope.of(context).unfocus();
    _newPhone.text = _phone.text;
    _familyName.clear();
    String? error;
    final created = await _modal<bool>(
      (sheetContext) => StatefulBuilder(
        builder: (context, update) {
          void submit() {
            if (c.createFamily(_newPhone.text, _familyName.text.trim())) {
              Navigator.pop(sheetContext, true);
            } else {
              update(
                () => error = t(
                  'சரியான குடும்ப எண்ணை உள்ளிடு. இந்த எண் ஏற்கனவே பதிவாகியிருக்கலாம்.',
                  'Enter a valid family number that has not already been added.',
                ),
              );
            }
          }

          return _sheetContent([
            _heading(t('புதிய குடும்பம்', 'New family')),
            _field(
              _newPhone,
              t('குடும்ப போன் எண்', 'Family phone number'),
              phone: true,
              maxLength: 16,
            ),
            _field(
              _familyName,
              t('குடும்பப் பெயர் (விருப்பம்)', 'Family name (optional)'),
              maxLength: 24,
              submit: submit,
            ),
            if (error != null) _message(error!),
            _action(t('குடும்பத்தை உருவாக்கு', 'Create family'), submit),
          ]);
        },
      ),
    );
    if (!mounted || created != true) return;
    setState(() => _error = null);
    _notice(t('குடும்பம் உருவாக்கப்பட்டது.', 'Family created.'));
  }

  List<Widget> _familyEntry() => [
    _heading(t('மாணவர் உள்நுழைவு', 'Student sign-in')),
    _field(
      _phone,
      t('குடும்ப போன் எண்', 'Family phone number'),
      phone: true,
      maxLength: 16,
      submit: () => unawaited(_openFamily()),
    ),
    _note(
      t(
        'இந்த எண் உள்நுழைவுக்காக சேவையகத்திற்கு அனுப்பப்படும். சேவையகம் அதை மறைக்கப்பட்ட வடிவில் மட்டுமே சேமிக்கும்; முழு எண் சேமிக்கப்படாது.',
        'This number is sent for family sign-in. The server stores only a protected hash, never the number.',
      ),
    ),
    if (_error case (final ta, final en)) _message(t(ta, en)),
    _action(
      t('குடும்பத்தைத் திற', 'Open family'),
      () => unawaited(_openFamily()),
    ),
    TextButton(
      onPressed: _createFamily,
      child: Text(t('புதிய குடும்பம்', 'New family')),
    ),
    TextButton(
      onPressed: () {
        FocusScope.of(context).unfocus();
        c.openDemoFamily();
        setState(() => _error = null);
      },
      child: Text(t('மாதிரிக் குடும்பத்தைத் திற', 'Open the demo family')),
    ),
  ];

  String _studentName(StudentRecord student) {
    if (student.id == 'demo-kavya') return t('காவ்யா', 'Kavya');
    if (student.id == 'demo-anbu') return t('அன்பு', 'Anbu');
    return student.name.isNotEmpty
        ? student.name
        : student.roll.isNotEmpty
        ? student.roll
        : t('மாணவர்', 'Student');
  }

  Widget _avatar(
    StudentRecord student, {
    double radius = 22,
    bool showPhoto = false,
  }) {
    final name = _studentName(student);
    final photo = showPhoto ? student.photoBytes : null;
    return CircleAvatar(
      radius: radius,
      foregroundImage: photo == null ? null : MemoryImage(photo),
      child: Text(name.characters.first),
    );
  }

  Future<void> _openPin(StudentRecord student) async {
    _pin.clear();
    _error = null;
    final unlocked = await _modal<bool>(
      (sheetContext) => StatefulBuilder(
        builder: (context, update) => _sheetContent(
          _pinScreen(student, update, () => Navigator.pop(sheetContext, true)),
        ),
      ),
    );
    if (!mounted) return;
    _pin.clear();
    _error = null;
    if (unlocked == true) _navigate(c.pathId == null ? 0 : 2);
  }

  List<Widget> _pinScreen(
    StudentRecord student,
    StateSetter update,
    VoidCallback unlock,
  ) => [
    Center(child: _avatar(student, radius: 32)),
    const SizedBox(height: 14),
    _heading(t('உன் படக் குறியீட்டைத் தொடு', 'Tap your picture PIN')),
    ..._pinPad((pin) {
      if (c.unlockStudent(student.id, pin)) {
        unlock();
      } else {
        _error = c.error == 'pin_locked'
            ? (
                'பல முறை தவறு. 30 நொடிகள் காத்திரு.',
                'Too many wrong tries. Wait 30 seconds.',
              )
            : (
                'படக் குறியீடு பொருந்தவில்லை. மீண்டும் முயற்சி செய்.',
                'Picture PIN did not match. Try again.',
              );
      }
    }, update: update),
    if (_error case (final ta, final en)) _message(t(ta, en)),
    if (student.id == 'demo-kavya')
      _note(
        t(
          'மாதிரிப் படக் குறியீடு: சூரியன், இலை, நட்சத்திரம்',
          'Demo PIN: sun, leaf, star',
        ),
      ),
    if (student.id == 'demo-anbu')
      _note(
        t(
          'மாதிரிப் படக் குறியீடு: மீன், நிலா, பூ',
          'Demo PIN: fish, moon, flower',
        ),
      ),
  ];

  void _backToFamily() => setState(() {
    _registration = null;
    _registrationDetails = null;
    _pin.clear();
    _error = null;
  });

  void _backRegistration() {
    FocusScope.of(context).unfocus();
    if (_registration == 'roll') {
      _backToFamily();
    } else {
      setState(() {
        _registration = _registration == 'pin' ? 'details' : 'roll';
        _pin.clear();
        _error = null;
      });
    }
    _scrollTop();
  }

  List<Widget> _registrationScreen() {
    if (_registration == 'pin') {
      return [
        _heading(
          t(
            'உன் படக் குறியீட்டுக்கு 3 படங்களைத் தொடு',
            'Tap three pictures for your PIN',
          ),
        ),
        _note(
          t(
            'அடுத்த முறை இதே வரிசையில் படங்களைத் தொடு.',
            'Remember the order. Tap it again next time to unlock your profile.',
          ),
        ),
        ..._pinPad((pin) {
          final ok = c.registerStudent(
            _roll.text,
            _name.text.trim(),
            pin,
            _registrationDetails!,
          );
          if (ok) {
            _registration = null;
            _registrationDetails = null;
            _destination = 0;
          } else {
            _registration = 'roll';
            _error = switch (c.error) {
              'name' => ('உன் பெயரைச் சரிபார்.', 'Check your first name.'),
              'roll_exists' => (
                'இந்த ரோல் எண்ணுக்கு ஏற்கனவே சுயவிவரம் உள்ளது.',
                'This roll number already has a profile.',
              ),
              _ => (
                'பதிவு செய்ய முடியவில்லை. ரோல் எண்ணைச் சரிபார்.',
                'Could not register. Check your roll number.',
              ),
            };
          }
          _scrollTop();
        }),
        TextButton(
          onPressed: _backRegistration,
          child: Text(t('பின்செல்', 'Back')),
        ),
      ];
    }
    if (_registration == 'details') {
      return [
        _heading(t('பள்ளி, குடும்ப விவரங்கள்', 'School and family details')),
        _DetailsForm(
          key: const ValueKey('registration'),
          language: c.language,
          initial: _registrationDetails ?? blankProfile(),
          saveLabel: t('தொடர்', 'Continue'),
          onSave: (profile) {
            setState(() {
              _registrationDetails = profile;
              _registration = 'pin';
            });
            _scrollTop();
          },
        ),
        if (_error case (final ta, final en)) _message(t(ta, en)),
        TextButton(
          onPressed: _backRegistration,
          child: Text(t('பின்செல்', 'Back')),
        ),
      ];
    }
    return [
      _heading(t('புதிய மாணவர்', 'New student')),
      _field(
        _roll,
        t('வகுப்பு 10-B-யில் உன் ரோல் எண்', 'Your roll number in Class 10-B'),
        numeric: true,
        maxLength: 2,
      ),
      _field(
        _name,
        t('உன் பெயர் (விருப்பம்)', 'Your first name (optional)'),
        maxLength: 24,
      ),
      _note(
        t(
          'ஆசிரியர் உன் பெயர், ரோல் எண், முன்னேற்றத்தைப் பார்ப்பார். பிற விவரங்கள் இந்த போனில் இருக்கும்.',
          'Your teacher sees your first name, roll number and progress. Other details stay on this phone.',
        ),
      ),
      if (_error case (final ta, final en)) _message(t(ta, en)),
      _action(t('தொடர்', 'Continue'), () {
        final roll = int.tryParse(_roll.text);
        final fullRoll = '10B-${_roll.text.padLeft(2, '0')}';
        final used = c.hasLocalStudentRoll(fullRoll);
        setState(() {
          _error = roll == null || roll == 0
              ? ('உன் ரோல் எண்ணை உள்ளிடு.', 'Enter your roll number.')
              : roll < 26
              ? (
                  'புதிய மாணவர்கள் 26 அல்லது அதற்கு மேல் உள்ள எண்ணைப் பயன்படுத்தவும்.',
                  'New students use a roll number from 26 to 99.',
                )
              : used
              ? (
                  'இந்த ரோல் எண்ணுக்கு ஏற்கனவே சுயவிவரம் உள்ளது.',
                  'This roll number already has a profile.',
                )
              : null;
          if (_error == null) _registration = 'details';
        });
        _scrollTop();
      }),
      TextButton(
        onPressed: _backRegistration,
        child: Text(t('வேறு நபர்', 'Someone else')),
      ),
    ];
  }

  List<Widget> _pinPad(
    ValueChanged<List<String>> onComplete, {
    StateSetter? update,
  }) {
    final change = update ?? setState;
    final pictures = [
      ('sun', t('சூரியன்', 'Sun'), Icons.wb_sunny_outlined),
      ('star', t('நட்சத்திரம்', 'Star'), Icons.star_border),
      ('leaf', t('இலை', 'Leaf'), Icons.eco_outlined),
      ('fish', t('மீன்', 'Fish'), Icons.set_meal_outlined),
      ('moon', t('நிலா', 'Moon'), Icons.nightlight_outlined),
      ('flower', t('பூ', 'Flower'), Icons.local_florist_outlined),
    ];
    return [
      Center(
        child: Semantics(
          label: t(
            '${_pin.length} படங்கள் தேர்வு செய்யப்பட்டன',
            '${_pin.length} of 3 pictures entered',
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    i < _pin.length ? Icons.circle : Icons.circle_outlined,
                    size: 12,
                    color: colors.primary,
                  ),
                ),
              IconButton(
                tooltip: t('அழி', 'Clear PIN'),
                onPressed: _pin.isEmpty ? null : () => change(_pin.clear),
                icon: const Icon(Icons.backspace_outlined),
              ),
            ],
          ),
        ),
      ),
      LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth < 280 ? 2 : 3;
          const spacing = 8.0;
          final width =
              (constraints.maxWidth - (columns - 1) * spacing) / columns;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final (id, label, icon) in pictures)
                SizedBox(
                  width: width,
                  child: OutlinedButton(
                    onPressed: () => change(() {
                      _error = null;
                      _pin.add(id);
                      if (_pin.length == 3) {
                        final values = List<String>.of(_pin);
                        _pin.clear();
                        onComplete(values);
                      }
                    }),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        children: [
                          Icon(icon, size: 28),
                          const SizedBox(height: 6),
                          Text(label, textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ];
  }

  List<Widget> _discover() {
    final unanswered = engine.questions
        .where((q) => !c.answers.containsKey(q['id']))
        .firstOrNull;
    if (unanswered == null) {
      if (c.profile['cls'] == null) {
        return [
          _heading(t('பள்ளி, குடும்ப விவரங்கள்', 'School and family details')),
          _note(
            t(
              'இந்த விவரங்கள் இந்த போனில் மட்டுமே இருக்கும்.',
              'These details stay on this phone.',
            ),
          ),
          _action(t('தொடர்', 'Continue'), () => _openDetails(firstRun: true)),
          _answerHistory(),
        ];
      }
      return [
        _heading(t('உன் திறன்கள்', 'Your skills')),
        _action(t('உன் திறன்களைப் பார்', 'See your skills'), () {
          setState(() => _skills = true);
          _scrollTop();
        }),
        TextButton(
          onPressed: _openDetails,
          child: Text(
            t(
              'பள்ளி, குடும்ப விவரங்களை மாற்று',
              'Edit school and family details',
            ),
          ),
        ),
        _answerHistory(),
      ];
    }
    final questionId = unanswered['id'] as String;
    final index = engine.questions.indexOf(unanswered) + 1;
    final options = (unanswered['opts'] as List).cast<JsonMap>();
    final voice = _voice;
    return [
      _note(
        t(
          'கேள்வி $index / ${engine.questions.length}',
          'Question $index of ${engine.questions.length}',
        ),
      ),
      _heading(localized(unanswered['q'])),
      if (c.voiceConfigured || _recording || _voiceBusy)
        OutlinedButton.icon(
          icon: Icon(_recording ? Icons.stop : Icons.mic_none),
          onPressed: _voiceBusy ? null : () => _toggleVoice(questionId),
          label: Text(
            _recording
                ? t('பதிவை நிறுத்து', 'Stop recording')
                : _voiceBusy
                ? t('பதிலைப் புரிந்துகொள்கிறோம்…', 'Understanding your answer…')
                : t('குரலில் பதிலளி', 'Answer by voice'),
          ),
        ),
      if (voice != null) ...[
        _note('“${voice.transcript}”'),
        _note(
          voice.optionId == null
              ? t('ஒரு படத்தைத் தொடு.', 'Tap a picture to answer.')
              : t(
                  'இது சரியா? ஒரு படத்தைத் தொடு.',
                  'Is this right? Tap a picture to confirm.',
                ),
        ),
        if (voice.simulated)
          _note(t('மாதிரிக் குரல் பதில்', 'Demo voice result')),
      ],
      if (_error case (final ta, final en)) _message(t(ta, en)),
      const SizedBox(height: 8),
      LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 520 ? 3 : 2;
          const spacing = 10.0;
          final width =
              (constraints.maxWidth - (columns - 1) * spacing) / columns;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final option in options)
                SizedBox(
                  width: width,
                  child: OutlinedButton(
                    style: voice?.optionId == option['id']
                        ? OutlinedButton.styleFrom(
                            backgroundColor: colors.secondaryContainer,
                            side: BorderSide(color: colors.primary, width: 2),
                          )
                        : null,
                    onPressed: () {
                      _clearVoice();
                      c.answer(questionId, option['id'] as String);
                      setState(() => _error = null);
                      _scrollTop();
                      _afterAnswers();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          Icon(_activityIcon(option['icon']), size: 30),
                          const SizedBox(height: 8),
                          Text(
                            localized(option['label']),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      if (c.student?.roll == '10B-07')
        TextButton(
          onPressed: () {
            _clearVoice();
            c.useSampleAnswers();
            setState(() => _error = null);
            _afterAnswers();
          },
          child: Text(
            t(
              'காவ்யாவின் மாதிரிப் பதில்களைப் பயன்படுத்து',
              'Use Kavya’s sample answers',
            ),
          ),
        ),
      if (c.answers.isNotEmpty) _answerHistory(),
    ];
  }

  void _afterAnswers() {
    if (c.answers.length < engine.questions.length) return;
    if (c.profile['cls'] == null || c.student?.id == 'demo-kavya') {
      _openDetails(firstRun: true);
    } else {
      setState(() => _skills = true);
    }
  }

  Widget _answerHistory() => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text(t('உன் பதில்கள்', 'Your answers')),
    children: [
      for (final question in engine.questions)
        for (final option in (question['opts'] as List).cast<JsonMap>())
          if (option['id'] == c.answers[question['id']])
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(localized(option['label'])),
              subtitle: Text(localized(question['q'])),
            ),
    ],
  );

  IconData _activityIcon(Object? icon) => switch (icon) {
    'ledger' => Icons.menu_book_outlined,
    'wrench' => Icons.build_outlined,
    'care' => Icons.favorite_border,
    'sprout' => Icons.spa_outlined,
    'needle' => Icons.design_services_outlined,
    'abacus' => Icons.calculate_outlined,
    'flask' => Icons.science_outlined,
    'screen' => Icons.computer_outlined,
    'speech' => Icons.chat_bubble_outline,
    'brush' => Icons.brush_outlined,
    'hammer' => Icons.handyman_outlined,
    'sun' => Icons.wb_sunny_outlined,
    _ => Icons.extension_outlined,
  };

  Future<void> _toggleVoice(String questionId) async {
    final wasRecording = _recording;
    final request = ++_voiceRequest;
    setState(() {
      _voiceBusy = true;
      _voice = null;
      _error = null;
    });
    VoiceResponse? result;
    var started = false;
    try {
      if (wasRecording) {
        result = await c.stopVoice(questionId);
      } else {
        started = await c.startVoice();
      }
    } catch (_) {
      // The picture choices remain available while voice is unavailable.
    }
    if (!mounted || request != _voiceRequest) {
      if (started) await c.cancelVoice();
      return;
    }
    setState(() {
      _voiceBusy = false;
      _recording = started;
      _voice = result;
    });
    if (!started && result == null) {
      _notice(
        t(
          'குரல் கிடைக்கவில்லை. ஒரு படத்தைத் தொடு.',
          'Voice is unavailable. Tap a picture to answer.',
        ),
      );
    }
  }

  List<Widget> _skillScreen() {
    final skills = engine.skillsFrom(c.answers).entries.toList()
      ..sort((a, b) {
        final score = b.value.compareTo(a.value);
        return score != 0 ? score : a.key.compareTo(b.key);
      });
    return [
      _heading(
        t('நீ ஏற்கனவே பயன்படுத்தும் திறன்கள்', 'Skills you already use'),
      ),
      for (final skill in skills.take(4)) ...[
        _subheading(localized(skillLabels[skill.key])),
        _note(
          [
            for (final question in engine.questions)
              for (final option in (question['opts'] as List).cast<JsonMap>())
                if (option['id'] == c.answers[question['id']] &&
                    (option['tags'] as Map).containsKey(skill.key))
                  localized(option['label']),
          ].join(' · '),
        ),
      ],
      _action(t('பாதைகளைப் பார்', 'Explore paths'), () => _navigate(1)),
      TextButton(
        onPressed: () async {
          final student = c.student;
          final confirmed = await _confirm(
            t('மீண்டும் பதில் சொல்வாயா?', 'Answer again?'),
            c.pathId == null
                ? t(
                    'உன் மூன்று பதில்களும் அழிக்கப்படும்.',
                    'This clears your three discovery answers.',
                  )
                : t(
                    'உன் பதில்களும் தற்போதைய திட்டமும் அழிக்கப்படும்.',
                    'This clears your discovery answers and current plan.',
                  ),
            t('மீண்டும் தொடங்கு', 'Start again'),
          );
          if (!confirmed || !mounted || c.student != student) return;
          c.resetAnswers();
          _navigate(0);
          _notice(
            t('உன் பதில்கள் அழிக்கப்பட்டன.', 'Discovery answers cleared.'),
          );
        },
        child: Text(t('மீண்டும் பதில் சொல்', 'Answer again')),
      ),
    ];
  }

  List<Widget> _paths() {
    if (c.answers.length < engine.questions.length) {
      return [
        _heading(t('உனக்கான பாதைகள்', 'Paths for you')),
        _note(
          t(
            'முதலில் மூன்று கேள்விகளுக்குப் பதில் சொல்.',
            'Answer the three questions to see your paths.',
          ),
        ),
        _action(t('தேடு', 'Discover'), () => _navigate(0)),
      ];
    }
    final recommendation = engine.recommend(c.answers, c.profile);
    final wildcard = recommendation.wild;
    final skills = engine.skillsFrom(c.answers);
    return [
      _heading(t('உனக்கான பாதைகள்', 'Paths for you')),
      for (final pick in recommendation.picks)
        _pathCard(pick['path'] as JsonMap, skills),
      if (wildcard != null) ...[
        _subheading(
          t('நீ யோசிக்காத ஒரு வாய்ப்பு', 'One more path to consider'),
        ),
        _pathCard(wildcard['path'] as JsonMap, skills),
      ],
    ];
  }

  Future<void> _playStory(JsonMap path) async {
    final story = localized(path['story']);
    unawaited(_speakStory(story));
    await _showSheet(localized(path['name']), [
      _note(story),
      _note(
        t(
          'இது ஒரு மாதிரிக் கதை. மாதிரியில் சாதனக் குரல் பயன்படுத்தப்படுகிறது.',
          'Illustrative story; the demo uses the device voice.',
        ),
      ),
      TextButton.icon(
        onPressed: () => _speakStory(story),
        icon: const Icon(Icons.volume_up_outlined),
        label: Text(t('மீண்டும் கேள்', 'Play again')),
      ),
      _subheading(t('பார்வையிட ஒரு இடம்', 'A place to visit')),
      _note(localized(path['visit'])),
    ]);
    await _stopSpeaking();
  }

  Future<void> _stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {
      // TTS is optional; the story text is always on screen.
    }
  }

  Future<void> _speakStory(String story) async {
    try {
      await _tts.setLanguage(c.language == 'ta' ? 'ta-IN' : 'en-IN');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
      await _tts.stop();
      await _tts.speak(story);
    } catch (_) {
      if (mounted) {
        _notice(
          t(
            'இந்த சாதனத்தில் மாதிரிக் குரல் இல்லை. கதை உரை திரையில் உள்ளது.',
            'Simulated voice is not available on this device. The story text is on screen.',
          ),
        );
      }
    }
  }

  Widget _pathCard(JsonMap path, Map<String, num> skills) {
    final id = path['id'] as String;
    final selected = c.pathId == id;
    final tags =
        (path['tags'] as JsonMap).entries
            .where((tag) => skills.containsKey(tag.key))
            .toList()
          ..sort(
            (a, b) => ((b.value as num) * skills[b.key]!).compareTo(
              (a.value as num) * skills[a.key]!,
            ),
          );
    final matches = tags
        .take(2)
        .map((tag) => localized(skillLabels[tag.key]))
        .join(', ');
    return Card.filled(
      margin: const EdgeInsets.only(bottom: 12),
      color: colors.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              localized(path['name']),
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            _note(localized(path['route'])),
            if (matches.isNotEmpty)
              _note(
                t('பொருந்தும் திறன்கள்: $matches', 'Matching skills: $matches'),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                TextButton(
                  onPressed: () => _playStory(path),
                  child: Text(t('கதையைக் கேள்', 'Listen to story')),
                ),
                FilledButton(
                  onPressed: () => _selectPath(path),
                  child: Text(
                    selected
                        ? t('திட்டத்தைப் பார்', 'View plan')
                        : t('இதைத் தேர்ந்தெடு', 'Choose this'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectPath(JsonMap path) async {
    final id = path['id'] as String;
    final student = c.student;
    if (c.pathId == id) {
      _navigate(2);
      return;
    }
    if (c.pathId != null) {
      final confirmed = await _confirm(
        t('பாதையை மாற்றவா?', 'Change your path?'),
        t(
          'புதிய திட்டம் உருவாகும். தற்போதைய திட்டத்தின் படிகள் அழிக்கப்படும்.',
          'Your new path replaces your current plan and its checked steps.',
        ),
        t('பாதையை மாற்று', 'Change path'),
      );
      if (!confirmed || !mounted || c.student != student) return;
    }
    c.choosePath(id);
    _navigate(2);
    _notice(t('உன் திட்டம் தயார்.', 'Your plan is ready.'));
  }

  List<Widget> _plan() {
    final path = currentPath;
    if (path == null) {
      return [
        _heading(t('உன் 4 வாரத் திட்டம்', 'Your 4-week plan')),
        _note(t('முதலில் ஒரு பாதையைத் தேர்ந்தெடு.', 'Choose a path first.')),
        _action(t('பாதைகளைப் பார்', 'Explore paths'), () => _navigate(1)),
      ];
    }
    final all = c.plan.expand((week) => week).toList();
    final done = all.where((task) => c.done.contains(task['id'])).length;
    final firstOpenWeek = c.plan.indexWhere(
      (week) => week.any((task) => !c.done.contains(task['id'])),
    );
    return [
      _heading(t('உன் 4 வாரத் திட்டம்', 'Your 4-week plan')),
      _note(localized(path['name'])),
      _note(
        t(
          '$done / ${all.length} படிகள் முடிந்தன',
          '$done of ${all.length} steps done',
        ),
      ),
      LinearProgressIndicator(value: all.isEmpty ? 0 : done / all.length),
      const SizedBox(height: 10),
      if (firstOpenWeek >= 0 && firstOpenWeek < c.plan.length - 1)
        OutlinedButton(
          onPressed: () {
            c.moveMissedTasks();
            _notice(
              t(
                'முடிக்காத படிகள் அடுத்த வாரத்துக்கு நகர்ந்தன.',
                'Open steps moved to the next week.',
              ),
            );
          },
          child: Text(t('ஒரு படி தவறியதா?', 'Missed a step?')),
        ),
      _subheading(t('வரவிருக்கும் தேதிகள்', 'Upcoming dates')),
      for (final date in engine.upcomingDates(path, c.profile))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 105,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        localized(date['month']),
                        localized(date['year']),
                      ].where((part) => part.isNotEmpty).join(' '),
                      style: TextStyle(
                        color: colors.onSecondaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (date['certainty'] != null)
                      Text(
                        localized(date['certainty']),
                        style: TextStyle(
                          color: colors.onSecondaryContainer,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      localized(date['title']),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (date['note'] != null) _note(localized(date['note'])),
                  ],
                ),
              ),
            ],
          ),
        ),
      for (final (index, week) in c.plan.indexed) ...[
        _subheading(t('வாரம் ${index + 1}', 'Week ${index + 1}')),
        if (week.isEmpty)
          _note(t('இந்த வாரம் படிகள் இல்லை.', 'No steps this week.')),
        for (final task in week)
          CheckboxListTile(
            value: c.done.contains(task['id']),
            onChanged: (value) =>
                c.setTask(task['id'] as String, value ?? false),
            title: Text(localized(task['text'])),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            secondary:
                (task['text'] as JsonMap)['en'] == 'Listen to two more stories'
                ? IconButton(
                    tooltip: t('கதையைக் கேள்', 'Play story'),
                    icon: const Icon(Icons.volume_up_outlined),
                    onPressed: () => _playStory(path),
                  )
                : null,
          ),
      ],
    ];
  }

  List<Widget> _support() {
    final evaluations = engine.evaluateAll(c.profile, currentPath);
    final excluded = evaluations.where(
      (evaluation) => evaluation['status'] == 'no',
    );
    return [
      _heading(t('உனக்குக் கிடைக்கும் உதவி', 'Support you can get')),
      for (final (statuses, label) in [
        (['yes', 'likely'], t('இப்போது', 'Now')),
        (['later'], t('பின்னர்', 'Later')),
        (['if'], t('படிப்பைப் பொறுத்து', 'Depends on your course')),
        (['ask'], t('ஒரு பதில் தேவை', 'Needs an answer')),
      ])
        if (evaluations.any(
          (evaluation) => statuses.contains(evaluation['status']),
        )) ...[
          _subheading(label),
          for (final evaluation in evaluations.where(
            (evaluation) => statuses.contains(evaluation['status']),
          ))
            _schemeCard(evaluation),
        ],
      if (excluded.isNotEmpty)
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(
            t(
              'உனக்குப் பொருந்தாதவை (${excluded.length})',
              'Other schemes (${excluded.length})',
            ),
          ),
          children: excluded.map(_schemeCard).toList(),
        ),
    ];
  }

  String _schemeReason(JsonMap evaluation) {
    final status = evaluation['status'];
    final scheme = evaluation['scheme'] as JsonMap;
    final trace = (evaluation['trace'] as List).cast<JsonMap>();
    JsonMap? checkFor(Object? result) =>
        trace.where((row) => row['r'] == result).firstOrNull?['c'] as JsonMap?;
    if (status == 'no') {
      if (evaluation['timing'] == 'past') {
        return t(
          '9, 10ஆம் வகுப்புகளுக்கு மட்டும்.',
          'Only for Classes 9 and 10.',
        );
      }
      final label = localized(checkFor(false)?['label']);
      return t('தேவை: $label', 'Requires: $label');
    }
    if (status == 'ask') {
      final label = localized(checkFor(null)?['label']);
      return label.isEmpty
          ? t('உன் வகுப்பைச் சொல்.', 'Add your class in your details.')
          : t(
              'விவரங்களில் பதில் சொல்: $label',
              'Answer in your details: $label',
            );
    }
    if (status == 'if') return localized(checkFor('path')?['ifText']);
    final reasons = [
      if (status == 'later')
        scheme['when'] == '11+'
            ? t('11ஆம் வகுப்பு முதல்', 'From Class 11')
            : t(
                'பட்டம், டிப்ளமோ அல்லது ITI-யில் சேரும்போது',
                'When you join a degree, diploma or ITI',
              ),
      for (final row in trace)
        if (row['r'] == 'future' && row['c']['future'] != null)
          localized(row['c']['future']),
      if (evaluation['likely'] == true)
        t(
          'உன் சமூகம் மத்திய OBC பட்டியலில் உள்ளதா என உறுதிசெய்.',
          'Confirm your community is on the central OBC list.',
        ),
    ];
    return reasons.isEmpty
        ? t('எல்லா நிபந்தனைகளும் பொருந்துகின்றன.', 'All conditions met.')
        : reasons.join(' · ');
  }

  Widget _schemeCard(JsonMap evaluation) {
    final scheme = evaluation['scheme'] as JsonMap;
    final status = evaluation['status'];
    final now = status == 'yes' || status == 'likely';
    final missing = (evaluation['missing'] as List).cast<String>();
    final source = scheme['source'] as JsonMap;
    final url = localized(source['url']);
    return Card.filled(
      color: colors.surfaceContainer,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              localized(scheme['name']),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            _note(localized(scheme['benefit'])),
            _note(_schemeReason(evaluation)),
            if (missing.isNotEmpty && (now || status == 'later')) ...[
              Text(
                t('இல்லாத ஆவணங்கள்', 'Missing documents'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              _note(
                missing.map((id) => localized(docs[id]['name'])).join(' · '),
              ),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (now)
                  FilledButton(
                    onPressed: () => _showChecklist(evaluation),
                    child: Text(
                      t('விண்ணப்பத்துக்குத் தயாராகு', 'Get ready to apply'),
                    ),
                  ),
                if (status == 'ask')
                  TextButton(
                    onPressed: _openDetails,
                    child: Text(t('விவரங்களை மாற்று', 'Edit details')),
                  ),
                if (url.isNotEmpty)
                  TextButton(
                    onPressed: () => _showSheet(
                      t('விதிகளுக்கான ஆதாரம்', 'Source for the rules'),
                      [
                        _note(localized(source['label'])),
                        _note(
                          t(
                            'சரிபார்த்த தேதி: 22 நவம்பர் 2026',
                            'Checked 22 November 2026',
                          ),
                        ),
                        SelectableText(url),
                        _action(
                          t('இணைப்பை நகலெடு', 'Copy link'),
                          () => Clipboard.setData(ClipboardData(text: url)),
                        ),
                      ],
                    ),
                    child: Text(t('ஆதாரம்', 'Source')),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showChecklist(JsonMap evaluation) {
    final scheme = evaluation['scheme'] as JsonMap;
    final missing = (evaluation['missing'] as List).cast<String>();
    _showSheet(localized(scheme['name']), [
      for (final id in (scheme['docs'] as List).cast<String>())
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            missing.contains(id)
                ? Icons.radio_button_unchecked
                : Icons.check_circle_outline,
          ),
          title: Text(localized(docs[id]['name'])),
          subtitle: Text(
            missing.contains(id)
                ? '${t('இல்லை', 'Missing')} · ${localized(docs[id]['how'])}'
                : t('உள்ளது', 'Have it'),
          ),
        ),
      _note(
        t(
          'இந்தத் திரையை உன் ஆசிரியர் அல்லது இ-சேவை பணியாளரிடம் காட்டு. அவர்கள் அதிகாரப்பூர்வ இணையதளத்தில் விண்ணப்பிப்பார்கள்.',
          'Show this screen to your teacher or the e-Sevai operator. They can submit your application on the official portal.',
        ),
      ),
      if (evaluation['likely'] == true)
        _note(
          t(
            'உன் சமூகம் மத்திய OBC பட்டியலில் உள்ளதா என ஆசிரியரிடம் உறுதிசெய்.',
            'Ask your teacher to confirm your community is on the central OBC list.',
          ),
        ),
    ]);
  }

  List<Widget> _profile(StudentRecord student) => [
    const SizedBox(height: 10),
    Center(child: _avatar(student, radius: 48, showPhoto: true)),
    const SizedBox(height: 16),
    Center(child: _heading(_studentName(student))),
    Center(
      child: Text(
        student.roll.isEmpty
            ? localized(student.role)
            : t('10ஆம் வகுப்பு · பிரிவு B', 'Class 10 · Section B'),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium,
      ),
    ),
    if (student.roll.isNotEmpty) ...[
      const SizedBox(height: 6),
      Center(child: _note(t('வகுப்புக் குறியீடு 10-B', 'Class code 10-B'))),
      Center(
        child: _note(
          t('ரோல் எண் ${student.roll}', 'Roll number ${student.roll}'),
        ),
      ),
    ],
    Center(
      child: OutlinedButton.icon(
        icon: const Icon(Icons.photo_outlined),
        onPressed: () => _photoActions(student),
        label: Text(
          student.photoBytes == null
              ? t('படத்தைச் சேர்', 'Add photo')
              : t('படத்தைத் திருத்து', 'Edit photo'),
        ),
      ),
    ),
    const SizedBox(height: 18),
    ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.edit_outlined),
      title: Text(t('பள்ளி, குடும்ப விவரங்கள்', 'School and family details')),
      trailing: const Icon(Icons.chevron_right),
      onTap: _openDetails,
    ),
  ];

  Future<T?> _modal<T>(WidgetBuilder builder) => showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    sheetAnimationStyle: _motion,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(top: false, child: Builder(builder: builder)),
    ),
  );

  Future<void> _photoActions(StudentRecord student) async {
    final oldPhoto = student.photoBytes;
    final action = await _modal<String>(
      (sheetContext) => _sheetContent([
        _subheading(t('சுயவிவரப் படம்', 'Profile photo')),
        ListTile(
          leading: const Icon(Icons.photo_library_outlined),
          title: Text(t('படத்தைத் தேர்ந்தெடு', 'Choose a photo')),
          onTap: () => Navigator.pop(sheetContext, 'pick'),
        ),
        if (oldPhoto != null)
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: Text(t('படத்தை நீக்கு', 'Remove photo')),
            onTap: () => Navigator.pop(sheetContext, 'remove'),
          ),
      ]),
    );
    if (!mounted || c.student != student || action == null) return;
    if (action == 'remove') {
      final confirmed = await _confirm(
        t('படத்தை நீக்கவா?', 'Remove your photo?'),
        t(
          'சுயவிவரத்திலிருந்து படம் நீங்கும்.',
          'This removes your current profile photo.',
        ),
        t('நீக்கு', 'Remove'),
      );
      if (!confirmed || !mounted || c.student != student) return;
      c.removePhoto();
      _notice(t('படம் நீக்கப்பட்டது.', 'Profile photo removed.'));
      return;
    }
    try {
      await c.pickPhoto();
      if (!mounted || c.student != student) return;
      if (c.error == 'photo') {
        _notice(
          t('படத்தைச் சேமிக்க முடியவில்லை.', 'Could not save the photo.'),
        );
      } else if (student.photoBytes != oldPhoto) {
        _notice(t('படம் சேமிக்கப்பட்டது.', 'Profile photo saved.'));
      }
    } catch (_) {
      if (mounted && c.student == student) {
        _notice(
          t('படத்தைச் சேமிக்க முடியவில்லை.', 'Could not save the photo.'),
        );
      }
    }
  }

  AnimationStyle get _motion => MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: Duration(milliseconds: 200),
          reverseDuration: Duration(milliseconds: 150),
        );

  Widget _sheetContent(List<Widget> children) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: children,
    ),
  );

  Future<void> _showSheet(String title, List<Widget> content) => _modal<void>(
    (sheetContext) => _sheetContent([
      _subheading(title),
      ...content,
      TextButton(
        onPressed: () => Navigator.pop(sheetContext),
        child: Text(t('முடிந்தது', 'Done')),
      ),
    ]),
  );

  void _notice(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
      snackBarAnimationStyle: _motion,
    );
  }

  Future<bool> _confirm(
    String title,
    String message,
    String action, {
    BuildContext? from,
  }) async {
    return await showDialog<bool>(
          context: from ?? context,
          animationStyle: _motion,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(t('ரத்து செய்', 'Cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _openDetails({bool firstRun = false}) {
    final student = c.student;
    if (student == null) return;
    final initial = c.profile;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (pageContext) => Scaffold(
          appBar: AppBar(
            title: Text(
              t('பள்ளி, குடும்ப விவரங்கள்', 'School and family details'),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: _DetailsForm(
                    language: c.language,
                    initial: initial,
                    sample: student.roll == '10B-07',
                    onSave: (profile) {
                      if (c.student?.id == student.id) c.updateProfile(profile);
                      Navigator.pop(pageContext);
                      if (mounted && firstRun) setState(() => _skills = true);
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openSettings() {
    unawaited(c.refreshVoiceAvailability());
    setState(_clearVoice);
    _modal<void>(
      (sheetContext) => AnimatedBuilder(
        animation: c,
        builder: (context, _) => _sheetContent([
          _heading(t('அமைப்புகள்', 'Settings')),
          _subheading(t('மொழி', 'Language')),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'ta', label: Text('தமிழ்')),
                ButtonSegment(value: 'en', label: Text('English')),
              ],
              selected: {c.language},
              onSelectionChanged: (value) => c.setLanguage(value.single),
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t('இருண்ட தோற்றம்', 'Dark mode')),
            value: Theme.of(context).brightness == Brightness.dark,
            onChanged: c.setDarkMode,
          ),
          if (!c.publicVoice)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.mic_none),
              title: Text(
                t('குரலுக்கான டெமோ கடவுக்குறியீடு', 'Demo passcode for voice'),
              ),
              onTap: () => _editPasscode(context),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.restart_alt),
            title: Text(t('மாதிரியை மீட்டமை', 'Reset demo')),
            onTap: () => _confirmReset(context),
          ),
          TextButton(
            onPressed: () => Navigator.pop(sheetContext),
            child: Text(t('முடிந்தது', 'Done')),
          ),
        ]),
      ),
    );
  }

  Future<void> _editPasscode(BuildContext context) async {
    var code = c.passcode;
    final result = await showDialog<String>(
      context: context,
      animationStyle: _motion,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          t('குரலுக்கான டெமோ கடவுக்குறியீடு', 'Demo passcode for voice'),
        ),
        content: TextFormField(
          initialValue: code,
          onChanged: (value) => code = value,
          keyboardType: TextInputType.number,
          obscureText: true,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(t('ரத்து செய்', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, code.trim()),
            child: Text(t('சேமி', 'Save')),
          ),
        ],
      ),
    );
    if (result != null && mounted && !c.publicVoice) {
      c.setPasscode(result);
      _notice(t('கடவுக்குறியீடு சேமிக்கப்பட்டது.', 'Voice passcode saved.'));
    }
  }

  Future<void> _confirmReset(BuildContext context) async {
    final confirm = await _confirm(
      t('மாதிரியை மீட்டமைக்கவா?', 'Reset the demo?'),
      t(
        'இந்தச் சாதனத்தில் உள்ள மாதிரித் தரவு அழிக்கப்படும். ரஞ்சன் குடும்பமும் அதன் மாணவர்களும் அப்படியே இருக்கும்.',
        'This clears demo families, profiles, and progress on this device. The Ranjan family and its students stay.',
      ),
      t('மீட்டமை', 'Reset'),
      from: context,
    );
    if (!confirm || !mounted) return;
    await c.resetDemo();
    if (!mounted) return;
    _backToFamily();
    _navigate(0);
    if (context.mounted) Navigator.pop(context);
    _notice(t('மாதிரி மீட்டமைக்கப்பட்டது. ரஞ்சன் குடும்பம் அப்படியே வைக்கப்பட்டது.', 'Demo reset. The Ranjan family was kept.'));
  }
}

class _DetailsForm extends StatefulWidget {
  const _DetailsForm({
    super.key,
    required this.language,
    required this.initial,
    required this.onSave,
    this.sample = false,
    this.saveLabel,
  });

  final String language;
  final JsonMap initial;
  final ValueChanged<JsonMap> onSave;
  final bool sample;
  final String? saveLabel;

  @override
  State<_DetailsForm> createState() => _DetailsFormState();
}

class _DetailsFormState extends State<_DetailsForm> {
  late JsonMap _profile = _copy(widget.initial);

  String t(String ta, String en) => widget.language == 'ta' ? ta : en;
  String localized(JsonMap value) => value[widget.language] as String;
  JsonMap _copy(JsonMap value) => {
    ...value,
    'docs': {...?value['docs'] as JsonMap?},
  };

  @override
  Widget build(BuildContext context) {
    final yesNo = [(true, t('ஆம்', 'Yes')), (false, t('இல்லை', 'No'))];
    final unknown = ('unknown', t('தெரியாது', 'Not sure'));
    final class12 = (_profile['cls'] as int? ?? 0) >= 12;
    final documents = _profile['docs'] as JsonMap;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t(
            'இந்த விவரங்கள் இந்த போனில் மட்டுமே இருக்கும்.',
            'These details stay on this phone.',
          ),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        if (widget.sample)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => setState(() => _profile = _copy(kavyaProfile)),
              child: Text(
                t(
                  'காவ்யாவின் மாதிரி விவரங்களைப் பயன்படுத்து',
                  'Use Kavya’s sample details',
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        _select('gender', t('பாலினம்', 'Gender'), [
          ('girl', t('பெண்', 'Girl')),
          ('boy', t('ஆண்', 'Boy')),
          ('third', t('மூன்றாம் பாலினம்', 'Third gender')),
        ]),
        _select('cls', t('வகுப்பு', 'Class'), [
          for (var i = 9; i <= 12; i++) (i, '$i'),
          (13, t('கல்லூரி / ITI முதல் ஆண்டு', 'College or ITI, year 1')),
        ]),
        _select('school', t('பள்ளி', 'School'), [
          ('govt', t('அரசு', 'Government')),
          ('aided', t('அரசு உதவி பெறும்', 'Government-aided')),
          ('private', t('தனியார்', 'Private')),
        ]),
        _select(
          'since6',
          t(
            '6ஆம் வகுப்பு முதல் இதே வகைப் பள்ளியா?',
            'Same kind of school since Class 6?',
          ),
          yesNo,
        ),
        _select('medium', t('பயிற்று மொழி', 'Medium of study'), [
          ('tamil', 'தமிழ்'),
          ('english', t('ஆங்கிலம்', 'English')),
        ]),
        _select('community', t('சமூகம்', 'Community'), [
          for (final label in ['SC', 'ST', 'BC', 'MBC', 'DNC', 'OC'])
            (label, label),
          ('NA', t('சொல்ல விருப்பமில்லை', 'Prefer not to say')),
        ]),
        _select('income', t('குடும்ப ஆண்டு வருமானம்', 'Family income a year'), [
          ('lt1', t('₹1 லட்சத்துக்குள்', 'Under ₹1 lakh')),
          ('1to2.5', t('₹1–2.5 லட்சம்', '₹1–2.5 lakh')),
          ('2.5to4.5', t('₹2.5–4.5 லட்சம்', '₹2.5–4.5 lakh')),
          ('4.5to8', t('₹4.5–8 லட்சம்', '₹4.5–8 lakh')),
          ('gt8', t('₹8 லட்சத்துக்கு மேல்', 'Over ₹8 lakh')),
          unknown,
        ]),
        _select(
          'firstGen',
          t(
            'குடும்பத்தில் முதல் பட்டதாரி நீதானா?',
            'Will you be the first graduate in your family?',
          ),
          [...yesNo, unknown],
        ),
        if (class12)
          _select(
            'top20',
            t(
              'உன் +2 மதிப்பெண் முதல் 20%-க்குள் உள்ளதா?',
              'Are your Class 12 marks in your board’s top 20%?',
            ),
            [...yesNo, unknown],
          ),
        const SizedBox(height: 8),
        Text(
          t('உன்னிடம் உள்ள ஆவணங்கள்', 'Documents you have'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        for (final document in docs.entries)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(localized(document.value['name'] as JsonMap)),
            value: documents[document.key] == true,
            onChanged: (value) =>
                setState(() => documents[document.key] = value ?? false),
          ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => widget.onSave(_copy(_profile)),
          child: Text(widget.saveLabel ?? t('சேமி', 'Save details')),
        ),
      ],
    );
  }

  Widget _select(String key, String label, List<(Object, String)> options) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 5),
            DropdownButtonFormField<Object>(
              key: ValueKey((key, _profile[key])),
              initialValue: options.any((entry) => entry.$1 == _profile[key])
                  ? _profile[key] as Object
                  : null,
              hint: Text(
                t('தேர்ந்தெடு', 'Choose'),
                overflow: TextOverflow.ellipsis,
              ),
              isExpanded: true,
              items: [
                for (final (value, title) in options)
                  DropdownMenuItem(
                    value: value,
                    child: Text(title, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _profile[key] = value),
            ),
          ],
        ),
      );
}
