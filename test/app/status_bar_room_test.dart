import 'package:escriba/app/platform/status_bar_room.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<double> topOf(WidgetTester tester, double top) async {
    late double seen;
    await tester.pumpWidget(MediaQuery(
      data: MediaQueryData(padding: EdgeInsets.only(top: top), viewPadding: EdgeInsets.only(top: top)),
      child: StatusBarRoom(child: Builder(builder: (context) {
        seen = MediaQuery.paddingOf(context).top;
        return const SizedBox();
      })),
    ));
    return seen;
  }

  testWidgets('the clock of an iPad in landscape has room', (tester) async {
    expect(await topOf(tester, 10), StatusBarRoom.needed);
    expect(await topOf(tester, 32), 32, reason: 'enough already');
    expect(await topOf(tester, 0), 0, reason: 'no status bar');
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('elsewhere nothing changes', (tester) async {
    expect(await topOf(tester, 10), 10);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
