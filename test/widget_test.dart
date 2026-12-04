import 'package:flutter_test/flutter_test.dart';
import 'package:medinotes/main.dart';

void main() {
  testWidgets('MediNotesApp smoke test builds cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const MediNotesApp());
    await tester.pump();
    expect(find.byType(MediNotesApp), findsOneWidget);
  });
}
