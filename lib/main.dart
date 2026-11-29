import 'package:flutter/widgets.dart';

import 'app/bootstrap.dart';
import 'app/e2e.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  E2e.init();
  runApp(const EscribaBootstrap());
}
