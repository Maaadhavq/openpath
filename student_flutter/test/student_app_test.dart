import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openpath_student/engine.dart';
import 'package:openpath_student/student_app.dart';
import 'package:openpath_student/student_controller.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  final engine = OpenPathEngine.fromJson(
    File('assets/questions.json').readAsStringSync(),
    File('assets/paths.json').readAsStringSync(),
    File('assets/prompts.json').readAsStringSync(),
  );

  setUp(() {
    final previous = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
  });

  Future<void> press(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  testWidgets(
    'phone: unlock, answer, choose a path, complete tasks and check support',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 780);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final controller = await StudentController.load(engine, apiUrl: '');
      addTearDown(controller.dispose);
      controller.setLanguage('en');
      await tester.pumpWidget(StudentApp(controller: controller));
      await tester.pumpAndSettle();

      await press(tester, find.text('Open the demo family'));
      await press(tester, find.text('Kavya'));
      expect(find.byType(BottomSheet), findsOneWidget);
      await press(tester, find.text('Sun'));
      await press(tester, find.text('Leaf'));
      await press(tester, find.text('Star'));
      for (final navigation in [
        'Discover',
        'Paths',
        'Plan',
        'Support',
        'Kavya',
      ]) {
        expect(
          find.widgetWithText(NavigationDestination, navigation),
          findsOneWidget,
        );
      }
      await press(tester, find.text('Writing the accounts'));
      await press(tester, find.text('Science'));
      await press(tester, find.text('Helping people'));
      expect(controller.answers, kavyaAnswers);

      expect(find.text('School and family details'), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<Object>), findsWidgets);
      await press(tester, find.text('Save details'));
      expect(find.text('Skills you already use'), findsOneWidget);
      await press(tester, find.text('Explore paths'));
      expect(find.text('Lab technician'), findsOneWidget);
      final labCard = find.ancestor(
        of: find.text('Lab technician'),
        matching: find.byType(Card),
      );
      await press(
        tester,
        find.descendant(of: labCard, matching: find.text('Choose this')),
      );
      expect(controller.pathId, 'labtech');
      expect(find.text('Your plan is ready.'), findsOneWidget);
      expect(find.text('Upcoming dates'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await press(tester, find.byType(CheckboxListTile).first);
      expect(controller.done, hasLength(1));
      await press(tester, find.text('Missed a step?'));
      expect(controller.plan.first.map((task) => task['id']), controller.done);
      expect(find.text('Open steps moved to the next week.'), findsOneWidget);

      await press(tester, find.text('Support'));
      await press(tester, find.text('Get ready to apply').first);
      expect(
        find.textContaining('Show this screen to your teacher'),
        findsOneWidget,
      );
      await press(tester, find.text('Done'));
      await press(tester, find.text('Paths'));
      await press(tester, find.text('Choose this').first);
      expect(find.byType(AlertDialog), findsOneWidget);
      await press(tester, find.text('Cancel'));
      expect(controller.pathId, 'labtech');
      expect(controller.done, hasLength(1));
      await press(tester, find.byKey(const ValueKey('profile-destination')));
      expect(find.text('Class code 10-B'), findsOneWidget);
      expect(find.text('Roll number 10B-07'), findsOneWidget);
      final profileName = find.descendant(
        of: find.byType(SingleChildScrollView),
        matching: find.text('Kavya'),
      );
      expect(tester.getCenter(profileName).dx, closeTo(180, 0.5));
      await press(tester, find.text('Add photo'));
      expect(find.text('Choose a photo'), findsOneWidget);
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.tapAt(const Offset(12, 24));
      await tester.pumpAndSettle();
      await press(tester, find.byTooltip('Lock profile'));
      expect(find.text('Roll number 10B-07'), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
    },
  );

  testWidgets('desktop: Tamil default, language and theme settings', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final controller = await StudentController.load(engine, apiUrl: '');
    addTearDown(controller.dispose);
    await tester.pumpWidget(StudentApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('மாணவர் உள்நுழைவு'), findsOneWidget);
    await press(tester, find.text('குடும்பத்தைத் திற'));
    expect(
      find.textContaining('இந்த எண்ணில் குடும்பம் கிடைக்கவில்லை'),
      findsOneWidget,
    );
    await press(tester, find.byTooltip('அமைப்புகள்'));
    expect(find.byType(BottomSheet), findsOneWidget);
    await press(tester, find.text('English'));
    expect(find.text('Settings'), findsOneWidget);
    final wasDark = controller.themeMode == ThemeMode.dark;
    await press(tester, find.widgetWithText(SwitchListTile, 'Dark mode'));
    expect(controller.themeMode, wasDark ? ThemeMode.light : ThemeMode.dark);
    await press(tester, find.text('Reset demo'));
    expect(find.byType(AlertDialog), findsOneWidget);
    await press(tester, find.text('Cancel'));
    await press(tester, find.text('Done'));
    expect(find.text('Student sign-in'), findsOneWidget);
    expect(
      find.textContaining('No family found for this number'),
      findsOneWidget,
    );
  });

  testWidgets('system back returns from registration and secondary tabs', (
    tester,
  ) async {
    final controller = await StudentController.load(engine, apiUrl: '');
    addTearDown(controller.dispose);
    controller.setLanguage('en');
    await tester.pumpWidget(StudentApp(controller: controller));
    await tester.pumpAndSettle();

    await press(tester, find.text('Open the demo family'));
    await press(tester, find.text('Add a student'));
    await tester.enterText(find.byType(TextField).first, '26');
    await press(tester, find.text('Continue'));
    expect(find.text('School and family details'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('New student'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await press(tester, find.text('Kavya'));
    for (final picture in ['Sun', 'Leaf', 'Star']) {
      await press(tester, find.text(picture));
    }
    await press(tester, find.text('Support'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
  });

  testWidgets('family creation accepts input in a compact sheet', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final controller = await StudentController.load(engine, apiUrl: '');
    addTearDown(controller.dispose);
    controller.setLanguage('en');
    await tester.pumpWidget(StudentApp(controller: controller));
    await tester.pumpAndSettle();
    await press(tester, find.text('New family'));
    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    final fields = find.descendant(of: sheet, matching: find.byType(TextField));
    await tester.enterText(fields.first, '9123456789');
    await tester.enterText(fields.last, 'Malar');
    await press(tester, find.text('Create family'));
    expect(controller.family?.name, 'Malar');
    expect(sheet, findsNothing);
    expect(find.text('Family created.'), findsOneWidget);
  });
}
