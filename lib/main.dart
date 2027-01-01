import 'package:flutter/widgets.dart';

import 'app/bootstrap.dart';
import 'app/e2e.dart';
import 'app/platform/viewport.dart';
import 'bench/bench_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // The engine has just replaced index.html's viewport tag; put back
  // viewport-fit=cover and no-zoom so touches land under the finger on iOS.
  installWritingViewport();
  E2e.init();
  runApp(benchAsked() ? const BenchApp() : const EscribaBootstrap());
}
