import 'package:engines/engines.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each shipped category has a picture and a colour that exist', () {
    for (final group in startingCategories) {
      expect(LookColour.values.asNameMap(), contains(group.colour));
      for (final category in [group, ...group.categories]) {
        expect(
          LookIcon.values.asNameMap(),
          contains(category.icon ?? group.icon),
          reason: category.key,
        );
      }
    }
  });
}
