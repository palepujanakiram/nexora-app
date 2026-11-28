import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'common/di/injector.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  runApp(const NexoraApp());
}
