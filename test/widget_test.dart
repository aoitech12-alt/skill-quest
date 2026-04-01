import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quiz_app/main.dart';

void main() {
  testWidgets('SkillQuest app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: SkillQuestApp(),
      ),
    );
    expect(find.text('SkillQuest'), findsOneWidget);
  });
}