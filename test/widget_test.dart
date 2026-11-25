import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/main.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const DebugTikApp());
    expect(find.byType(DebugTikApp), findsOneWidget);
  });
}
