import 'package:flutter_test/flutter_test.dart';
import 'package:openpad_ai/main.dart';

void main() {
  testWidgets('OpenPadApp supports adding multiple pages',
      (WidgetTester tester) async {
    await tester.pumpWidget(const OpenPadApp());
    expect(find.text('OpenPad AI'), findsOneWidget);
    expect(find.text('Page 1 / 1'), findsOneWidget);

    await tester.tap(find.text('Add Page'));
    await tester.pumpAndSettle();

    expect(find.text('Page 2 / 2'), findsOneWidget);
  });
}
