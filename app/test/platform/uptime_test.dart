@TestOn('linux')
library;

import 'dart:io';

import 'package:expense_manager/platform/uptime.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('is the time since the start, the sleep in it', () {
    Duration told() => Duration(
      milliseconds:
          (double.parse(
                    File('/proc/uptime').readAsStringSync().split(' ').first,
                  ) *
                  1000)
              .floor(),
    );
    final before = told();
    final uptime = readUptime();
    final after = told();
    // The system tells it in hundredths.
    const grain = Duration(milliseconds: 10);
    expect(uptime, greaterThanOrEqualTo(before - grain));
    expect(uptime, lessThanOrEqualTo(after + grain));
    expect(readUptime(), greaterThanOrEqualTo(uptime));
  });
}
