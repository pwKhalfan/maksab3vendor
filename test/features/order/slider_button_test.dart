import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_store/features/order/widgets/slider_button_widget.dart';

void main() {
  Widget host({
    required VoidCallback action,
    bool ltr = true,
    bool dismissible = false,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: SliderButton(
            action: action,
            label: const Text('swipe'),
            width: 320,
            height: 50,
            buttonSize: 45,
            radius: 10,
            dismissThresholds: 0.5,
            dismissible: dismissible,
            shimmer: false,
            vibrationFlag: false,
            isLtr: ltr,
            icon: const Icon(Icons.double_arrow_sharp),
          ),
        ),
      ),
    );
  }

  testWidgets('swipe on the label completes the status action', (tester) async {
    var calls = 0;
    await tester.pumpWidget(host(action: () => calls++));

    await tester.drag(find.byType(SliderButton), const Offset(200, 0));
    await tester.pump();

    expect(calls, 1);
  });

  testWidgets('a short swipe snaps back and the next full swipe still works', (tester) async {
    var calls = 0;
    await tester.pumpWidget(host(action: () => calls++));

    await tester.drag(find.byType(SliderButton), const Offset(30, 0));
    await tester.pumpAndSettle();
    expect(calls, 0);

    await tester.drag(find.byType(SliderButton), const Offset(200, 0));
    await tester.pump();
    expect(calls, 1);
  });

  testWidgets('a rebuild during the swipe does not drop it', (tester) async {
    var calls = 0;
    await tester.pumpWidget(host(action: () => calls++));

    final gesture = await tester.startGesture(tester.getCenter(find.byType(SliderButton)));
    await gesture.moveBy(const Offset(80, 0));
    await tester.pump();
    await tester.pumpWidget(host(action: () => calls++));
    await gesture.moveBy(const Offset(140, 0));
    await gesture.up();
    await tester.pump();

    expect(calls, 1);
  });

  testWidgets('arabic swipe moves toward the start edge', (tester) async {
    var calls = 0;
    await tester.pumpWidget(host(action: () => calls++, ltr: false));

    await tester.drag(find.byType(SliderButton), const Offset(200, 0));
    await tester.pump();
    expect(calls, 0);

    await tester.drag(find.byType(SliderButton), const Offset(-200, 0));
    await tester.pump();
    expect(calls, 1);
  });
}
