import 'package:expense_manager/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the empty app starts and shows its name', (tester) async {
    await tester.pumpWidget(const ExpenseManagerApp());
    expect(find.text('Expense Manager'), findsOneWidget);
  });
}
