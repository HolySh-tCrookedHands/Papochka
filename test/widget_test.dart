import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/main.dart';

void main() {
  testWidgets('Отображается экран выбора роли кофейни Papochka', (
    tester,
  ) async {
    await tester.pumpWidget(const PapochkaApp());

    expect(find.text('Касса Бариста'), findsOneWidget);
    expect(find.text('Экран Кухни / Бара'), findsOneWidget);
    expect(find.text('Табло Клиентов'), findsOneWidget);
  });
}
