import 'package:flutter_test/flutter_test.dart';
import 'package:openpad_ai/main.dart';

void main() {
  testWidgets('OpenPadApp supports multiple pages and Capsule tool',
      (WidgetTester tester) async {
    await tester.pumpWidget(const OpenPadApp());
    expect(find.text('OpenPad AI'), findsOneWidget);
    expect(find.text('Page 1 / 1'), findsOneWidget);
    expect(find.text('Capsule'), findsOneWidget);

    await tester.tap(find.text('Add Page'));
    await tester.pumpAndSettle();

    expect(find.text('Page 2 / 2'), findsOneWidget);
  });
}
