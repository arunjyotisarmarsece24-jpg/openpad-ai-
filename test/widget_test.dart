import 'package:flutter_test/flutter_test.dart';
import 'package:openpad_ai/main.dart';

void main() {
  testWidgets('OpenPadApp renders writing pad title', (WidgetTester tester) async {
    await tester.pumpWidget(const OpenPadApp());
    expect(find.text('OpenPad AI'), findsOneWidget);
  });
}
