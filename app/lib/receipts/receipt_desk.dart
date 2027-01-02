import 'dart:typed_data';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/entry_memory.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/receipts/receipt_form.dart';
import 'package:expense_manager/receipts/receipt_image.dart';
import 'package:expense_manager/receipts/receipt_pdf.dart';
import 'package:expense_manager/receipts/receipt_photos.dart';
import 'package:expense_manager/receipts/receipt_reader.dart';
import 'package:expense_manager/receipts/receipt_review.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// How many prices the user put right.
int pricesIn(Map<int, ItemSaid> said) =>
    said.values.where((one) => one.amount != null).length;

/// A receipt that the user looks at before its expense is saved (`SCR-005`).
final class ReceiptAtHand {
  const new({
    required this.id,
    required this.form,
    this.photo,
    this.read,
    this.said = const {},
    this.accounts = const {},
    this.opened,
    this.pays,
    this.areWaysUnsure = false,
    this.isPhotoKept = false,
    this.isReadAgain = false,
    this.arePricesLost = false,
  });

  /// Of its draft.
  final String id;

  /// What was read, as the form of an entry.
  final EntryForm form;

  /// The copy that is kept, a picture or a PDF. Null when it is not there any
  /// more.
  final Uint8List? photo;

  bool get isOfPdf => isPdf(photo ?? Uint8List(0));

  /// As it was read. Null when nothing could be.
  final ReceiptDraft? read;

  /// What the user put right of its lines, by their order.
  final Map<int, ItemSaid> said;

  /// What was [read], with its lines as the user put them right.
  ReceiptDraft? get draft =>
      said.isEmpty ? read : read?.withItems(itemsSaid(read!.items, said));

  /// The account of each way to pay that is known, by its order: two cards can
  /// print the same name.
  final Map<int, String> accounts;

  /// The photo as it was taken, to look for its paper again. Null for a draft
  /// that was opened again: only its paper was kept.
  final OpenedPhoto? opened;

  /// The entry of the ledger that paid a part of it.
  final Payment? pays;

  /// Two ways paid as much, and nothing says which of them [pays] is: their
  /// names say nothing for the next time.
  final bool areWaysUnsure;

  /// The user kept the photo with another entry, that it was taken off.
  final bool isPhotoKept;

  /// In another currency: whether the ledger has the purchase already was asked
  /// for the amounts of the first one.
  final bool isReadAgain;

  /// It was opened again for an account of another currency: the prices that
  /// the user had put right were of the first one.
  final bool arePricesLost;

  /// The same receipt once the user [said] that of the line of [order].
  ReceiptAtHand saying(int order, ItemSaid said) => _with(
    said: {...this.said, order: said}
      ..removeWhere((_, one) => one == (name: null, amount: null)),
  );

  ReceiptAtHand _with({required Map<int, ItemSaid> said}) => ReceiptAtHand(
    id: id,
    form: form,
    photo: photo,
    read: read,
    said: said,
    accounts: accounts,
    opened: opened,
    pays: pays,
    areWaysUnsure: areWaysUnsure,
    isPhotoKept: isPhotoKept,
    isReadAgain: isReadAgain,
    arePricesLost: arePricesLost,
  );

  /// The same receipt for [entry], which paid [part] of it: the entry becomes
  /// the whole purchase, and another account pays the rest (`CAP-007`
  /// acceptance 6 and 11).
  ReceiptAtHand paidBy(Payment entry, Money part) {
    final ways = draft!.paidWith;
    final same = [
      for (final (order, way) in ways.indexed)
        if (way.amount == part) order,
    ];
    final own = same.where((order) => accounts[order] == entry.accountId);
    final free = same.where((order) => accounts[order] == null);
    final paid = own.firstOrNull ?? free.firstOrNull ?? same.first;
    return ReceiptAtHand(
      id: id,
      form: EntryForm.of(entry).copyWith(amount: form.amount),
      photo: photo,
      read: read,
      said: said,
      accounts: {
        for (var order = 0; order < ways.length; order++)
          order: ?(order == paid
              ? entry.accountId
              : accounts[order] == entry.accountId
              ? null
              : accounts[order]),
      },
      opened: opened,
      pays: entry,
      areWaysUnsure: same.length > 1 && own.isEmpty && free.length != 1,
      isPhotoKept: isPhotoKept,
    );
  }
}

/// Keeps the photos of receipts and has them read (`CAP-007`).
final class ReceiptDesk {
  const new(this._ref);

  final Ref _ref;

  Store get _store => _ref.read(storeProvider);

  /// Keeps the [paper] of the photo [opened], then reads it. In the place of
  /// the drafts [instead], when the photo is taken or cut again. Tells its own
  /// draft [onBegun]: what follows may fail.
  Future<ReceiptAtHand> read(
    CutPaper paper, {
    required OpenedPhoto opened,
    required void Function(String id) onBegun,
    Set<String> instead = const {},
  }) async {
    final photos = await _ref.read(receiptPhotosProvider.future);
    final id = await photos.begin(paper.kept);
    onBegun(id);
    for (final one in instead) {
      await discard(one);
    }
    return await _read(id, paper.forReader, paper.kept, opened: opened);
  }

  /// Keeps a PDF as it is, then reads its [words], or its pages when they say
  /// no total: it may hold a picture only (`CAP-007` acceptance 12). As
  /// [read] does. Null, and nothing is kept, when it cannot be drawn, or when
  /// the user went elsewhere meanwhile ([isClosed]).
  Future<ReceiptAtHand?> readPdf(
    Uint8List file,
    List<String> words, {
    required void Function(String id) onBegun,
    required bool Function() isClosed,
    Set<String> instead = const {},
  }) async {
    final photos = await _ref.read(receiptPhotosProvider.future);
    // One that closes the app as it is drawn would do so at each opening: all
    // that will be drawn of it is drawn once before.
    if ((await _ref.read(receiptPdfsProvider).pictures(file)).isEmpty) {
      return null;
    }
    final pages = await _pagesOf(file, words);
    if (isClosed()) return null;
    final id = await photos.begin(file);
    onBegun(id);
    for (final one in instead) {
      await discard(one);
    }
    return await _readPdf(id, file, words, pages);
  }

  /// Those to read as photos: none when its [words] say the total.
  Future<List<GreyPaper>> _pagesOf(Uint8List file, List<String> words) async =>
      (await _understood(words)).total == null
      ? await _ref.read(receiptPdfsProvider).forReader(file)
      : const [];

  Future<ReceiptAtHand> _readPdf(
    String id,
    Uint8List file,
    List<String> words,
    List<GreyPaper> pages, {
    bool isPhotoKept = false,
  }) async {
    var (lines, source) = (words, ReceiptSource.pdf);
    var draft = await _understood(words);
    if (draft.total == null) {
      List<String>? seen;
      for (final page in pages) {
        final read = await _ref
            .read(receiptReaderProvider)
            .read(page.grey, width: page.width, height: page.height);
        if (read != null) (seen ??= []).addAll(read);
      }
      if (seen != null) {
        final other = await _understood(seen);
        if (other.total != null || words.isEmpty) {
          (lines, source, draft) = (seen, ReceiptSource.tesseract, other);
        }
      }
    }
    // A phone that cannot read pictures leaves it for later.
    if (lines.isNotEmpty || source == ReceiptSource.tesseract) {
      await _keepRead(id, lines, draft, source);
    }
    return await _made(id, draft, file, isPhotoKept: isPhotoKept);
  }

  /// Opens a draft again. One that the app was closed on before it was read is
  /// read now. Null when it is no draft any more.
  Future<ReceiptAtHand?> open(String id) async {
    final kept = await _store.receipts.read(id);
    if (kept == null || kept.state != ReceiptState.draft) return null;
    final photos = await _ref.read(receiptPhotosProvider.future);
    final photo = switch (kept.photo) {
      final photo? => await photos.open(photo),
      null => null,
    };
    if (kept.source == ReceiptSource.none && photo != null) {
      if (isPdf(photo)) {
        final words =
            await _ref.read(receiptPdfsProvider).text(photo) ?? const [];
        return await _readPdf(
          id,
          photo,
          words,
          await _pagesOf(photo, words),
          isPhotoKept: kept.isPhotoKept,
        );
      }
      final grey = await _ref.read(receiptImagesProvider).again(photo);
      if (grey != null) {
        return await _read(id, grey, photo, isPhotoKept: kept.isPhotoKept);
      }
    }
    final draft = await _understood(kept.lines);
    final before = await _pricesSaidOf(id);
    // The account may be another one since: what is shown is what is kept.
    if (kept.source != ReceiptSource.none) {
      await _keepRead(id, kept.lines, draft, kept.source);
    }
    return await _made(
      id,
      draft,
      photo,
      isPhotoKept: kept.isPhotoKept,
      arePricesLost: await _pricesSaidOf(id) < before,
    );
  }

  /// Reads a receipt again as one in [currency], of a [country]: amounts are
  /// not written the same way in another one. Null when it stays as it is: its
  /// own currency is printed, it completes an entry, or nothing was read.
  Future<ReceiptAtHand?> readIn(
    ReceiptAtHand hand,
    Currency currency, {
    required String country,
  }) async {
    if (hand.pays != null || (hand.draft?.isCurrencyPrinted ?? false)) {
      return null;
    }
    final kept = await _store.receipts.read(hand.id);
    if (kept == null ||
        kept.state != ReceiptState.draft ||
        kept.source == ReceiptSource.none) {
      return null;
    }
    final draft = await _readAs(kept.lines, currency, country);
    await _keepRead(hand.id, kept.lines, draft, kept.source);
    return await _made(
      hand.id,
      draft,
      hand.photo,
      opened: hand.opened,
      isPhotoKept: hand.isPhotoKept,
      isReadAgain: true,
    );
  }

  /// The payments of the ledger that may be this purchase already, once its
  /// [day] and its [total] are known (`CAP-007` acceptance 6).
  Future<List<PaidAlready>> alreadyPaid(
    ReceiptAtHand hand, {
    required Day day,
    required Money total,
  }) => _store.receipts.alreadyPaid(
    day: day,
    total: total,
    // One that is known is written in the ledger under its own name.
    shop: hand.draft?.payeeId == null ? hand.draft?.shop : hand.form.payee,
    ways: [
      for (final way in hand.draft?.paidWith ?? const <ReceiptPayment>[])
        way.amount,
    ],
  );

  /// Keeps what the user [said] of the line of [order] at once: it outlives
  /// the page (`CAP-007` acceptance 13).
  Future<void> say(String id, int order, ItemSaid said) =>
      _store.receipts.say(id, order, said, _ref.read(changeProvider)());

  /// Gives the receipt to [entry], which is in the ledger already and stays as
  /// it is.
  Future<void> attach(ReceiptAtHand hand, Payment entry) async {
    final path = await _store.receipts.attach(
      hand.id,
      entry.id!,
      _ref.read(changeProvider)(),
      // No switch was shown: what was kept once stays.
      keepsPhoto: hand.isPhotoKept || await keepsPhotos(),
      accounts: ReceiptReview.of(hand).namesFor(entry, null),
    );
    await drop(path);
  }

  /// Whether the photo of a receipt stays once its expense is saved, unless the
  /// user says otherwise for one (`DCN-026`).
  Future<bool> keepsPhotos() async =>
      await _store.settings.read(SettingKey.receiptPhotos) != 'no';

  /// Takes a receipt off its entry: it waits again with the drafts.
  Future<void> detach(String id) =>
      _store.receipts.detach(id, _ref.read(changeProvider)());

  /// Throws a draft away, with its photo.
  Future<void> discard(String id) async {
    final path = await _store.receipts.discard(id, _ref.read(changeProvider)());
    await drop(path);
  }

  /// Deletes the photo that the ledger let go.
  Future<void> drop(String? path) async =>
      await (await _ref.read(receiptPhotosProvider.future)).drop(path);

  Future<ReceiptAtHand> _read(
    String id,
    GreyPaper paper,
    Uint8List photo, {
    OpenedPhoto? opened,
    bool isPhotoKept = false,
  }) async {
    final (:grey, :width, :height) = paper;
    final lines = await _ref
        .read(receiptReaderProvider)
        .read(grey, width: width, height: height);
    final draft = await _understood(lines ?? const []);
    if (lines != null) {
      await _keepRead(id, lines, draft, ReceiptSource.tesseract);
    }
    return await _made(
      id,
      draft,
      photo,
      opened: opened,
      isPhotoKept: isPhotoKept,
    );
  }

  Future<int> _pricesSaidOf(String id) async =>
      pricesIn(await _store.receipts.saidOf(id));

  Future<void> _keepRead(
    String id,
    List<String> lines,
    ReceiptDraft draft,
    ReceiptSource source,
  ) => _store.receipts.keepRead(
    id,
    lines: lines,
    draft: draft,
    source: source,
    languages: source == ReceiptSource.tesseract ? 'fra' : null,
    change: _ref.read(changeProvider)(),
  );

  /// The account of the last entry, whose country says how amounts are written.
  Future<(List<Account>, String?)> _accounts() async {
    final all = await _store.accounts.watch().first;
    final last = (await _ref.read(entryMemoryProvider).start()).accountId;
    return (
      [
        for (final account in all)
          if (!account.isArchived) account,
      ],
      last,
    );
  }

  Future<ReceiptDraft> _understood(List<String> lines) async {
    final (accounts, last) = await _accounts();
    final account =
        accounts.where((one) => one.id == last).firstOrNull ??
        accounts.firstOrNull;
    return await _readAs(
      lines,
      account?.currency ?? Currency.of('EUR'),
      account?.country ?? otherCountry,
    );
  }

  Future<ReceiptDraft> _readAs(
    List<String> lines,
    Currency currency,
    String country,
  ) async => readReceipt(
    lines,
    country: country,
    accountCurrency: currency,
    payees: await _store.payees.finder(),
    today: _ref.read(todayProvider),
  );

  Future<ReceiptAtHand> _made(
    String id,
    ReceiptDraft read,
    Uint8List? photo, {
    OpenedPhoto? opened,
    bool isPhotoKept = false,
    bool isReadAgain = false,
    bool arePricesLost = false,
  }) async {
    // A drawing is read as words too: a name alone is nothing.
    final isRead =
        read.total != null || read.day != null || read.items.isNotEmpty;
    // A shop that the user named before keeps that name (`ENG-025` rule 18).
    final payeeId = !isRead
        ? null
        : await _store.receipts.payeeOf(
            read.shopKeys,
            isNamed: read.shop != null || read.payeeId != null,
          );
    final draft = !isRead
        ? null
        : payeeId == null
        ? read
        : read.ofPayee(payeeId);
    final (accounts, last) = await _accounts();
    final known = await _store.receipts.accountsOf([
      for (final way in read.paidWith) way.label,
    ]);
    final given = [
      for (final way in read.paidWith)
        accountOf(way, accounts: accounts, known: known),
    ];
    return ReceiptAtHand(
      id: id,
      photo: photo,
      read: draft,
      said: draft == null ? const {} : await _store.receipts.saidOf(id),
      accounts: {
        // One account is not two ways to pay: only the user can say which.
        for (final (order, id) in given.indexed)
          if (id != null && given.where((one) => one == id).length == 1)
            order: id,
      },
      opened: opened,
      isPhotoKept: isPhotoKept,
      isReadAgain: isReadAgain,
      arePricesLost: arePricesLost,
      form: formOfReceipt(
        draft,
        account: accountFor(
          draft,
          accounts: accounts,
          known: known,
          last: last,
        ),
        payees: await _store.payees.watch().first,
      ),
    );
  }
}

/// Whether the photos stay, unless the user says otherwise for one. On until it
/// is switched off (`DCN-026`).
final keepsPhotosProvider = Provider<bool>(
  (ref) => ref.watch(settingsProvider).value?[SettingKey.receiptPhotos] != 'no',
);

Future<void> keepPhotos(WidgetRef ref, {required bool isOn}) => ref
    .read(storeProvider)
    .settings
    .write(
      SettingKey.receiptPhotos,
      isOn ? 'yes' : 'no',
      now: ref.read(clockProvider)().toUtc(),
    );

final receiptDeskProvider = Provider<ReceiptDesk>(ReceiptDesk.new);

/// The receipts that were photographed and wait for the user.
final receiptDraftsProvider = StreamProvider<List<KeptReceipt>>(
  (ref) => ref.watch(storeProvider).receipts.watchDrafts(),
  retry: (_, _) => null,
);

/// The receipt that an entry has, and its photo.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final receiptOfProvider = StreamProvider.autoDispose
    .family<KeptReceipt?, String>(
      (ref, entryId) => ref.watch(storeProvider).receipts.watchOf(entryId),
      retry: (_, _) => null,
    );

/// The entries that have a receipt.
final withReceiptProvider = StreamProvider<Set<String>>(
  (ref) => ref.watch(storeProvider).receipts.watchEntries(),
  retry: (_, _) => null,
);

/// A photo that is kept, as it was. Null when its file is not there.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final receiptPhotoProvider = FutureProvider.autoDispose
    .family<Uint8List?, ReceiptPhoto>(
      (ref, photo) async =>
          await (await ref.watch(receiptPhotosProvider.future)).open(photo),
      retry: (_, _) => null,
    );

/// The pages of a PDF that is held, as pictures. None when it cannot be opened.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final pdfPicturesProvider = FutureProvider.autoDispose
    .family<List<PdfPicture>, Uint8List>(
      (ref, file) => ref.watch(receiptPdfsProvider).pictures(file),
      retry: (_, _) => null,
    );

/// What was printed on a receipt that is kept.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final receiptLinesProvider = FutureProvider.autoDispose
    .family<List<KeptLine>, String>(
      (ref, id) => ref.watch(storeProvider).receipts.linesOf(id),
      retry: (_, _) => null,
    );

/// The names that the user gave to the lines of the receipt `id` on earlier
/// ones of the shop `payee`, each by what is printed.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final namesAtShopProvider = FutureProvider.autoDispose
    .family<Map<String, String>, ({String id, String payee})>((ref, of) async {
      final (:id, :payee) = of;
      final store = ref.watch(storeProvider);
      final folded = foldName(payee);
      final known = (await ref.watch(payeesProvider.future))
          .where((one) => foldName(one.name) == folded)
          .firstOrNull;
      if (known == null) return const {};
      final lines = await store.receipts.linesOf(id);
      return await store.receipts.namesAt(known.id, [
        for (final line in lines) line.printed,
      ]);
    }, retry: (_, _) => null);

/// Whether this phone has a photo: a file that leaves it says that it has none.
// The type of a provider that is let go is not exported.
// ignore: specify_nonobvious_property_types
final hasPhotosProvider = StreamProvider.autoDispose<bool>((ref) async* {
  final receipts = ref.watch(storeProvider).receipts;
  final photos = await ref.watch(receiptPhotosProvider.future);
  yield* receipts.watchPhotosInUse().map(photos.isAnyHere);
}, retry: (_, _) => null);
