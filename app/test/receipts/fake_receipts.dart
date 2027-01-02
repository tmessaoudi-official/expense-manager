import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:engines/engines.dart' show Currency, Payment, readReceipt;
import 'package:expense_manager/platform/file_to_share.dart';
import 'package:expense_manager/platform/receipt_pictures.dart';
import 'package:expense_manager/platform/shared_file.dart';
import 'package:expense_manager/receipts/paper.dart';
import 'package:expense_manager/receipts/receipt_image.dart';
import 'package:expense_manager/receipts/receipt_pdf.dart';
import 'package:expense_manager/receipts/receipt_photos.dart';
import 'package:expense_manager/receipts/receipt_reader.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:image/image.dart' as image;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';

/// The receipt of the examples: the shop is not known, the total is.
const someReceipt = [
  'CHEZ LEA', '21/12/2026', 'PAIN 5,00', 'VIN ROUGE 15,00', 'REMISE -2,00', //
  'TOTAL 18,00', 'CB 18,00',
];

/// A discount under one article, and one that may be of all.
const someReceiptOfDiscounts = [
  'CHEZ LEA', '21/12/2026', 'PAIN 5,00', 'VIN ROUGE 15,00', //
  'REMISE IMMEDIATE -2,00', 'FROMAGE 4,00', 'REMISE FIDELITE -1,00', //
  'TOTAL 21,00', 'CB 21,00',
];

/// The same purchase, paid in two ways.
const someReceiptOfTwo = [
  'CHEZ LEA', '21/12/2026', 'PAIN 5,00', 'VIN ROUGE 15,00', 'REMISE -2,00', //
  'TOTAL 18,00', 'TITRES RESTAURANT 8,00', 'CB 10,00',
];

/// Lines that say how much was taken, of a shop with a number that only it has.
const someReceiptOfWeights = [
  'CHEZ LEA', 'SIRET 732 829 320 00074', '21/12/2026', //
  'OLIVES VERTES 1,22', '0,175 kg x 6,99 EUR/kg', 'HU(LE 7,40', //
  'YAOURT 2,97', '3 x 0,99', 'TOTAL 11,59', 'CB 11,59',
];

/// A photo of [lines] on a table, for whoever looks at the screens.
image.Image drawnReceipt(List<String> lines) {
  final photo = image.Image(width: 300, height: 400, numChannels: 4)
    ..clear(image.ColorRgba8(120, 84, 60, 255));
  image.fillRect(
    photo,
    x1: 30,
    y1: 40,
    x2: 270,
    y2: 360,
    color: image.ColorRgba8(246, 244, 238, 255),
  );
  for (final (at, line) in lines.indexed) {
    image.drawString(
      photo,
      line,
      font: image.arial14,
      x: 48,
      y: 64 + at * 30,
      color: image.ColorRgba8(40, 40, 40, 255),
    );
  }
  return photo;
}

final image.Image _drawn = drawnReceipt(someReceipt);

/// What the camera gives: [FakeReceipts] plays what is made of it.
final Uint8List somePhoto = image.encodeJpg(_drawn);

/// What the app of a shop gives: [FakeReceipts] says what is in it.
final Uint8List somePdfFile = ascii.encode('%PDF-1.4');

/// The camera, the pictures of the phone, and the reader, as a test wants them.
final class FakeReceipts
    implements
        ReceiptPictures,
        ReceiptImages,
        ReceiptReader,
        ReceiptPdfs,
        SharedFile,
        FileToShare {
  new(this.folder, {this.lines, this.photo});

  final Directory folder;

  /// What the reader finds. Null when the phone has none.
  List<String>? lines;

  /// The words of a PDF. None when it holds pictures, null when it cannot be
  /// opened.
  List<String>? words = someReceipt;

  int pages = 1;

  /// False for one whose pages cannot be drawn, whatever its words say.
  bool isDrawn = true;

  /// The pages of a PDF are drawn once this ends.
  Completer<void>? drawing;

  /// The PDF asks for a password.
  bool isPdfLocked = false;

  /// Null when the user comes back without one.
  Uint8List? photo;

  /// The one that was taken before the app was closed.
  Uint8List? before;

  /// It does not come back.
  bool isLost = false;

  /// Reading ends in an error.
  bool isIll = false;

  bool hasCamera = true;

  /// The picture is on a server that cannot be reached.
  bool isAway = false;
  bool isPicture = true;
  bool isPaperFound = true;
  final _Vault _vault = _Vault();

  bool get isLocked => _vault.isLocked;
  set isLocked(bool isLocked) => _vault.isLocked = isLocked;

  /// The reader ends once this does.
  Completer<void>? holds;

  int timesRead = 0;

  /// What another app shares: a file, or why it does not come.
  Object? _shared;
  void Function()? _tell;

  void share(Object file) {
    _shared = file;
    _tell?.call();
  }

  /// What was given to another app, by its name.
  final List<({String name, Uint8List bytes})> given = [];

  /// The phone opens no sheet.
  bool givesNothing = false;

  @override
  Future<void> give(String name, Uint8List bytes, {required Rect from}) async {
    if (givesNothing) throw Exception('no sheet');
    given.add((name: name, bytes: bytes));
  }

  @override
  void onCome(void Function() tell) => _tell = tell;

  @override
  Future<Uint8List?> receive() async {
    final file = _shared;
    _shared = null;
    if (file is Exception) throw file;
    return file as Uint8List?;
  }

  /// Where the paper was when it was cut.
  final List<Corners> cuts = [];

  List<Override> get overrides => [
    receiptPicturesProvider.overrideWithValue(this),
    receiptImagesProvider.overrideWithValue(this),
    receiptReaderProvider.overrideWithValue(this),
    receiptPdfsProvider.overrideWithValue(this),
    sharedFileProvider.overrideWithValue(this),
    fileToShareProvider.overrideWithValue(this),
    // Not the folder of the ledger: it would be opened for true, and the turn
    // that openings take outlives the time of a test.
    receiptPhotosProvider.overrideWith(
      (ref) async => _photosOf(ref.watch(storeProvider)),
    ),
  ];

  /// A ledger that holds the purchase of [someReceipt], and its receipt: the
  /// photo alone when it could not be read.
  Future<void> fillKept(Store store, {bool isRead = true}) async {
    await fillReceiptPaid(store);
    final paid = (await store.entries.watchLatest(limit: 99).first)
        .whereType<Payment>()
        .firstWhere((one) => one.payee == 'Chez Lea');
    final id = await _photosOf(store).begin(somePhoto);
    if (isRead) {
      await store.receipts.keepRead(
        id,
        lines: someReceipt,
        draft: readReceipt(
          someReceipt,
          accountCurrency: Currency.of('EUR'),
          country: 'FR',
          payees: await store.payees.finder(),
          today: testDay,
        ),
        source: .tesseract,
        languages: 'fra',
        change: testChange(),
      );
    }
    await store.receipts.attach(id, paid.id!, testChange(), keepsPhoto: true);
  }

  ReceiptPhotos _photosOf(Store store) => ReceiptPhotos(
    folder: Directory('${folder.path}/photos'),
    vault: _vault,
    receipts: store.receipts,
    change: testChange,
  );

  /// The files of the photos that are kept.
  List<File> get files {
    final photos = Directory('${folder.path}/photos');
    return photos.existsSync()
        ? photos.listSync().whereType<File>().toList()
        : const [];
  }

  @override
  Future<Uint8List?> take() async => hasCamera ? photo : throw const NoCamera();

  @override
  Future<Uint8List?> pick() async =>
      isAway ? throw const PhotoNotRead() : photo;

  @override
  Future<Uint8List?> lost() async =>
      isLost ? throw const PhotoNotRead() : before;

  @override
  Future<bool> isAsking() async => false;

  /// From the files of the phone.
  @override
  Future<Uint8List?> file() async => isAway
      ? throw const PhotoNotRead()
      : isTooLarge
      ? throw const FileTooLarge()
      : photo;

  @override
  Future<List<String>?> text(Uint8List file) async =>
      isPdfLocked ? throw const PdfLocked() : words;

  @override
  Future<List<GreyPaper>> forReader(Uint8List file) async => [_grey];

  @override
  Future<List<PdfPicture>> pictures(Uint8List file) async {
    await drawing?.future;
    return words == null || !isDrawn
        ? const []
        : [
            for (var at = 0; at < pages; at++)
              (jpeg: somePhoto, width: 300, height: 400),
          ];
  }

  bool isTooLarge = false;

  @override
  Future<OpenedPhoto?> open(Uint8List photo) async => isTooLarge
      ? throw const PictureTooLarge()
      : isPicture
      ? (
          pixels: Pixels(300, 400, _drawn.getBytes()),
          paper: isPaperFound
              ? (
                  topLeft: const Point(0.1, 0.1),
                  topRight: const Point(0.9, 0.1),
                  bottomRight: const Point(0.9, 0.9),
                  bottomLeft: const Point(0.1, 0.9),
                )
              : wholePhoto,
        )
      : null;

  static final GreyPaper _grey = (grey: Uint8List(4), width: 2, height: 2);

  @override
  Future<CutPaper> cut(Pixels photo, Corners paper) async {
    cuts.add(paper);
    return (kept: somePhoto, forReader: _grey);
  }

  @override
  Future<GreyPaper?> again(Uint8List kept) async => _grey;

  @override
  Future<List<String>?> read(
    Uint8List grey, {
    required int width,
    required int height,
  }) async {
    timesRead++;
    await holds?.future;
    if (isIll) throw Exception('ill');
    return lines;
  }
}

final class _Vault implements KeyVault {
  bool isLocked = false;

  @override
  Future<KeyReading> read() async => isLocked
      ? const KeyUnreadable()
      : KeyFound(Uint8List.fromList(List.generate(keyLength, (at) => at)));

  @override
  Future<void> write(Uint8List key) async {}
}
