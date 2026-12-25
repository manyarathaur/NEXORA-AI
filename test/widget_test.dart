
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_ai/main.dart';

void main() {
  testWidgets('NEXORA AI app opens', (WidgetTester tester) async {
    await tester.pumpWidget(const NexoraAI());
    await tester.pump();

    expect(find.byType(NexoraAI), findsOneWidget);
  });
}
