import 'package:material_ui/material_ui.dart';

void main() => runApp(const ExpenseManagerApp());

/// The empty app of `WPK-001`: it only proves that the build starts.
class ExpenseManagerApp extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
    title: 'Expense Manager',
    home: Scaffold(body: Center(child: Text('Expense Manager'))),
  );
}
