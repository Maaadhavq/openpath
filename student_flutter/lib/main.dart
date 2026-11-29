import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'engine.dart';
import 'student_app.dart';
import 'student_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final content = await Future.wait([
    rootBundle.loadString('assets/questions.json'),
    rootBundle.loadString('assets/paths.json'),
    rootBundle.loadString('assets/prompts.json'),
  ]);
  final engine = OpenPathEngine.fromJson(content[0], content[1], content[2]);
  final controller = await StudentController.load(engine);
  runApp(StudentApp(controller: controller));
}
