import 'package:flutter_test/flutter_test.dart';
import 'package:kelalshop_mobile/main.dart';

void main() {
  testWidgets('KelalShopApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KelalShopApp());
    expect(find.byType(KelalShopApp), findsOneWidget);
  });
}
