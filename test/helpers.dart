import 'dart:io';

import 'package:escriba/app/app.dart';
import 'package:escriba/app/mock_view_models.dart';
import 'package:escriba/app/view_models.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps the app at a logical [size]; returns its view models.
Future<NotebookViewModels> pumpApp(WidgetTester tester, Size size, {bool reduceMotion = false}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (reduceMotion) {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  final vms = mockViewModels();
  await tester.pumpWidget(EscribaApp(viewModels: vms));
  // A short fixed pump; tests that need it call pumpAndSettle.
  await tester.pump(const Duration(milliseconds: 100));
  return vms;
}

/// Lets a page flip finish.
Future<void> finishFlip(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Turns to the section whose tab has [tabKey].
Future<void> openTab(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(Key('tab-$name')));
  await finishFlip(tester);
}

String pageTitle(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('page-title'))).data!;

/// Draws a stroke through [points] (global coordinates) with a finger.
Future<void> drawStroke(
  WidgetTester tester,
  List<Offset> points, {
  PointerDeviceKind kind = PointerDeviceKind.touch,
}) async {
  final g = await tester.startGesture(points.first, kind: kind);
  for (final p in points.skip(1)) {
    await g.moveTo(p);
    await tester.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Loads the bundled handwriting fonts so layout tests measure real text
/// (the default test font is much wider).
Future<void> loadUiFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (family, file) in const [('Kalam', 'Kalam-Regular.ttf'), ('Caveat', 'Caveat-Bold.ttf'), ('GreatVibes', 'GreatVibes-Regular.ttf')]) {
    final bytes = File('assets/fonts/ui/$file').readAsBytesSync();
    final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
}

/// Loads the bundled script fonts (assets/fonts/script) under their
/// pubspec family names, for screenshots with real native-script text.
Future<void> loadScriptFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final family in const [
    'NotoSans',
    'Amiri',
    'LXGWWenKai',
    'LXGWWenKaiTC',
    'KleeOne',
    'NotoSansHebrew',
    'NotoSansDevanagari',
    'GowunDodum',
    'GveretLevin',
    'MarckScript',
    'NotoSansTelugu',
    'PlaywriteUSModern',
    'PlaywriteES',
    'PlaywriteFRModerne',
  ]) {
    final bytes = File('assets/fonts/script/$family-Regular.ttf').readAsBytesSync();
    final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
}
