import 'package:flutter_test/flutter_test.dart';
import 'package:triebwerk_example/main.dart';

void main() {
  testWidgets('playground lists every module', (tester) async {
    await tester.pumpWidget(const TriebwerkExampleApp());
    expect(find.text('Triebwerk playground'), findsOneWidget);
    expect(find.text('World map'), findsOneWidget);
    expect(find.text('Narrative session'), findsOneWidget);
    expect(find.text('Walk and actors'), findsOneWidget);
    expect(find.text('Traffic'), findsOneWidget);
  });

  testWidgets('session playground can wait and travel', (tester) async {
    await tester.pumpWidget(const TriebwerkExampleApp());
    await tester.tap(find.text('Narrative session'));
    await tester.pumpAndSettle();
    expect(find.text('Town Square'), findsOneWidget);
    await tester.tap(find.text('Wait 30 min'));
    await tester.pump();
    expect(find.text('Monday 1 January · 08:30'), findsOneWidget);
    await tester.tap(find.text('Home · 6 min'));
    await tester.pump();
    expect(find.text('Home'), findsWidgets);
  });
}
