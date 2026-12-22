// The throwaway app of WPK-002 (`FND-007`, VER-001). Deleted once it has run.

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Migrator;
import 'package:expense_manager/platform/secure_key_vault.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path_provider/path_provider.dart';
import 'package:store/src/database.dart';
import 'package:store/src/opening/cipher.dart';
import 'package:store/store.dart';
import 'package:timezone/data/latest.dart' as zones;
import 'package:timezone/timezone.dart' as zones;
import 'package:workmanager/workmanager.dart';

/// Version 2 exists here only.
final class _Next extends StoreDatabase {
  new(super.e);

  @override
  int get schemaVersion => 2;

  @override
  Map<int, Future<void> Function(Migrator)> get steps => {
    1: (migrator) =>
        customStatement('ALTER TABLE household ADD COLUMN note TEXT'),
  };
}

Future<Directory> _folder() async =>
    Directory('${(await getApplicationSupportDirectory()).path}/ledger');

Uint8List _newKey() {
  final random = Random.secure();
  return Uint8List.fromList([
    for (var i = 0; i < keyLength; i++) random.nextInt(256),
  ]);
}

@pragma('vm:entry-point')
void background() => Workmanager().executeTask((task, input) async {
  final folder = await _folder();
  final opening = await openStore(
    folder: folder,
    vault: const SecureKeyVault(),
    newKey: _newKey,
    opener: Opener.background,
  );
  if (opening is! StoreOpened) {
    File('${folder.parent.path}/proof_task').writeAsStringSync('$opening');
    return true;
  }
  await opening.store.settings.write(
    'proof.task',
    'the task was here',
    now: DateTime.now(),
  );
  await opening.store.close();
  File('${folder.parent.path}/proof_task').writeAsStringSync('ran');
  return true;
});

Future<String> _first() async {
  final opening = await openStore(
    folder: await _folder(),
    vault: const SecureKeyVault(),
    newKey: _newKey,
  );
  if (opening is! StoreOpened) return 'did not open: $opening';
  await opening.store.settings.write('proof.row', 'kept', now: DateTime.now());
  await opening.store.close();

  await Workmanager().initialize(background);
  await Workmanager().registerOneOffTask(
    'proof',
    'proof',
    initialDelay: const Duration(seconds: 30),
  );

  final notifications = FlutterLocalNotificationsPlugin();
  await notifications.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );
  zones.initializeTimeZones();
  await notifications.zonedSchedule(
    id: 1,
    title: 'Proof reminder',
    body: 'Shown with the app closed',
    scheduledDate: zones.TZDateTime.now(zones.UTC)
        .add(const Duration(seconds: 60)),
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails('proof', 'Proof'),
    ),
    androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
  );
  return 'PROOF 1 READY';
}

Future<String> _second() async {
  final reading = await const SecureKeyVault().read();
  if (reading is! KeyFound) return 'no key';
  final db = _Next(
    openEncrypted(
      File('${(await _folder()).path}/${LedgerFiles.database}'),
      reading.key,
      newestVersion: 2,
      mayMigrate: true,
      mayCreate: false,
    ),
  );
  final rows = await db
      .customSelect("SELECT value FROM setting WHERE key LIKE 'proof.%'")
      .get();
  final version = await db.customSelect('PRAGMA user_version').getSingle();
  await db.customSelect('SELECT note FROM household').get();
  final found = [for (final row in rows) row.read<String>('value')]..sort();
  return 'PROOF 2: ${found.join(', ')}, version ${version.data.values.first}';
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String words;
  try {
    final file = File('${(await _folder()).path}/${LedgerFiles.database}');
    words = file.existsSync() ? await _second() : await _first();
  } on Object catch (error) {
    words = 'FAILED: $error';
  }
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: Text(words)),
    ),
  );
}
