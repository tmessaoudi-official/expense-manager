import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:expense_manager/backup/backup_refused.dart';
import 'package:store/store.dart';

/// What one try at the passphrase costs, whoever tries: this phone, or someone
/// who found the file.
typedef KeyCost = ({int memory, int passes, int lanes});

/// The least that OWASP names for Argon2id: 19 MiB, 2 passes, 1 lane.
const KeyCost usualCost = (memory: 19 * 1024, passes: 2, lanes: 1);

/// One line of readable JSON in front of the sealed blocks
/// (06-architecture.md §9). Nothing in it is trusted before a block opens: each
/// block is sealed together with these very [bytes].
final class BackupHeader {
  const new _(this.bytes, this.cost, this.salt, this.block);

  /// One with a key of its own.
  factory fresh({
    KeyCost cost = usualCost,
    int block = _usualBlock,
    Random? chance,
  }) => ._write(cost, _drawn(chance ?? Random.secure()), block);

  /// One of several files that share a key, the one of this [salt]. Each says
  /// something no other one does: a block of one would fit into another, for it
  /// is this line that ties the blocks to their file.
  factory sharing({
    required Uint8List salt,
    required KeyCost cost,
    int block = _usualBlock,
    Random? chance,
  }) => ._write(cost, salt, block, file: _drawn(chance ?? Random.secure()));

  factory _write(KeyCost cost, Uint8List salt, int block, {Uint8List? file}) {
    final line = jsonEncode({
      'format': _format,
      'version': _version,
      'key': {
        'function': _function,
        'memory_kib': cost.memory,
        'passes': cost.passes,
        'lanes': cost.lanes,
        'salt': base64Encode(salt),
        'passphrase': _passphrase,
      },
      'cipher': _cipher,
      'block': block,
      'photos': false,
      // Whoever reads it need not know what this is.
      if (file != null) 'file': base64Encode(file),
    });
    return ._(utf8.encode('$line\n'), cost, salt, block);
  }

  /// The header at the start of [file].
  factory read(Uint8List file) {
    final end = file.take(_longest).toList().indexOf(_newline);
    if (end < 0) throw const BackupRefused(.notABackup);
    final Map<String, Object?> line;
    try {
      line = readWholeJson(utf8.decode(Uint8List.sublistView(file, 0, end)));
    } on FormatException {
      throw const BackupRefused(.notABackup);
    }
    if (line['format'] != _format) throw const BackupRefused(.notABackup);
    // Photos come with a later version of the app.
    if (line['version'] case final int version
        when version > _version || line['photos'] == true) {
      throw const BackupRefused(.newer);
    }
    if (line
        case {
          'version': _version,
          'key': {
            'function': _function,
            // A file that asks for more would only exhaust the phone.
            'memory_kib': final int memory && <= 256 * 1024,
            'passes': final int passes && >= 1 && <= 16,
            'lanes': final int lanes && >= 1 && <= 8,
            'salt': final String salt && != '',
            'passphrase': _passphrase,
          },
          'cipher': _cipher,
          'block': final int block && >= 1024 && <= 16 * 1024 * 1024,
          'photos': false,
        }
        when memory >= 8 * lanes) {
      return ._(
        Uint8List.sublistView(file, 0, end + 1),
        (memory: memory, passes: passes, lanes: lanes),
        _bytesOf(salt),
        block,
      );
    }
    throw const BackupRefused(.damaged);
  }

  static const _format = 'expense-manager-backup';
  static const _version = 1;
  static const _function = 'argon2id';
  static const _cipher = 'xchacha20-poly1305';

  /// The passphrase becomes bytes as it was typed. A rule that would take two
  /// ways to type one letter as the same gets another name.
  static const _passphrase = 'utf-8-as-typed';
  static const _newline = 0x0A;
  static const _longest = 1024;
  static const int _usualBlock = 1024 * 1024;

  static Uint8List _drawn(Random random) =>
      Uint8List.fromList([for (var i = 0; i < 16; i++) random.nextInt(256)]);

  static Uint8List _bytesOf(String salt) {
    try {
      final bytes = base64Decode(salt);
      if (bytes.length >= 16) return bytes;
    } on FormatException {
      // Refused below.
    }
    throw const BackupRefused(.damaged);
  }

  final Uint8List bytes;
  final KeyCost cost;
  final Uint8List salt;

  /// How much of the content each block holds. The last one may hold less.
  final int block;
}
