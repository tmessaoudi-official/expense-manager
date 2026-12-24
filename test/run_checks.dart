/// Runs every check in the current folder and writes the exit code it would
/// give after what it says. `checks_stop_the_build_test.dart` starts it: one
/// program for all of them, as reading Dart code takes long to compile.
library;

import 'dart:io';

import '../tool/check_apk.dart' as apk;
import '../tool/check_deps.dart' as deps;
import '../tool/check_engine_code.dart' as engine_code;
import '../tool/check_network.dart' as network;
import '../tool/check_one_currency.dart' as one_currency;
import '../tool/check_platforms.dart' as platforms;
import '../tool/check_private_files.dart' as private_files;
import '../tool/check_store.dart' as store;
import '../tool/check_tables.dart' as tables;
import '../tool/check_texts.dart' as texts;
import '../tool/check_vectors.dart' as vectors;

void main() {
  <String, void Function()>{
    'check_apk': () => apk.main(['aapt2', 'app.apk', 'release']),
    'check_deps': deps.main,
    'check_engine_code': engine_code.main,
    'check_network': network.main,
    'check_one_currency': one_currency.main,
    'check_platforms': platforms.main,
    'check_private_files': private_files.main,
    'check_store': () => store.main([]),
    'check_tables': tables.main,
    'check_texts': () => texts.main([]),
    'check_vectors': vectors.main,
  }.forEach((name, check) {
    exitCode = 0;
    check();
    stderr.writeln('== $name $exitCode');
  });
  exitCode = 0;
}
