import 'dart:async';
import 'dart:typed_data';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/receipts/paper.dart';
import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/receipts/receipt_image.dart';
import 'package:expense_manager/receipts/receipt_pdf.dart';
import 'package:expense_manager/receipts/receipt_photos.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/accounts/account_form.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/receipts/add_receipt.dart';
import 'package:expense_manager/ui/receipts/already_paid.dart';
import 'package:expense_manager/ui/receipts/paper_outline.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The entry a receipt is given to, and who says that it was.
typedef ReceiptOf = ({Payment entry, void Function(String sentence) told});

/// Finds the paper in the photo of a receipt and has it read, then opens the
/// form with what was read (`SCR-005`). The user is asked where the paper is
/// only when it does not stand out, or when they come back to say it. A PDF has
/// no paper to find.
class ReceiptScreen extends ConsumerStatefulWidget {
  const new(Uint8List this.photo, {this.instead = const {}, this.of, super.key})
    : id = null,
      opened = null;

  /// Opens the draft [id] again.
  const new again(String this.id, {this.of, super.key})
    : photo = null,
      opened = null,
      instead = const {};

  /// To show where the paper of the photo [opened] is, in the place of the
  /// drafts [instead].
  const new cut(
    OpenedPhoto this.opened, {
    required this.instead,
    this.of,
    super.key,
  }) : photo = null,
       id = null;

  /// Or a PDF.
  final Uint8List? photo;
  final String? id;
  final OpenedPhoto? opened;
  final Set<String> instead;

  /// The entry it is the receipt of, when the user said so.
  final ReceiptOf? of;

  @override
  ConsumerState<ReceiptScreen> createState() => _ReceiptScreenState();
}

enum _Trouble {
  notOpened,
  tooLarge,
  locked,
  failed,
  noPdf,
  password,

  /// Another app shared it before there was anything to pay with.
  noAccount,
}

class _ReceiptScreenState extends ConsumerState<ReceiptScreen> {
  late OpenedPhoto? _opened = widget.opened;
  late Corners? _paper = widget.opened?.paper;

  /// While the user says where the paper is.
  late bool _isAsking = widget.opened != null;
  _Trouble? _trouble;

  /// The draft of this photo, once it is kept: one for each time it was tried.
  final Set<String> _begun = {};

  /// What was read. A second try after it does not read again.
  ReceiptAtHand? _hand;

  /// While the user says which of these it is.
  List<PaidAlready> _already = const [];

  @override
  void initState() {
    super.initState();
    if (!_isAsking) unawaited(_work());
  }

  /// Two taps are one answer.
  bool _isAnswering = false;

  /// The user went elsewhere: nothing is asked or changed any more.
  bool get _isClosed => !mounted || !ModalRoute.of(context)!.isActive;

  /// From where it stopped: a second try takes no other photo.
  Future<void> _work() async {
    setState(() => _trouble = null);
    try {
      final owner = ref.read(storeProvider).identity.watchOwner();
      if (await owner.first == null) {
        if (mounted) setState(() => _trouble = _Trouble.noAccount);
        return;
      }
      if (_isClosed) return;
      final desk = ref.read(receiptDeskProvider);
      final ReceiptAtHand? hand;
      if (_hand case final read?) {
        hand = read;
      } else if (widget.id case final id?) {
        hand = await desk.open(id);
      } else if (widget.photo case final file? when isPdf(file)) {
        final words = await ref.read(receiptPdfsProvider).text(file);
        if (_isClosed) return;
        if (words == null) return setState(() => _trouble = _Trouble.noPdf);
        hand = await desk.readPdf(
          file,
          words,
          onBegun: _begun.add,
          isClosed: () => _isClosed,
          instead: {...widget.instead, ..._begun},
        );
        if (_isClosed) return;
        if (hand == null) return setState(() => _trouble = _Trouble.noPdf);
      } else {
        final images = ref.read(receiptImagesProvider);
        if (_opened == null) {
          final opened = await images.open(widget.photo!);
          if (_isClosed) return;
          if (opened == null) {
            return setState(() => _trouble = _Trouble.notOpened);
          }
          final isFound = opened.paper != wholePhoto;
          setState(() {
            _opened = opened;
            _paper = opened.paper;
            _isAsking = !isFound;
          });
          if (!isFound) return;
        }
        final opened = _opened!;
        final paper = await images.cut(opened.pixels, _paper!);
        // Nothing was kept yet.
        if (_isClosed) return;
        hand = await desk.read(
          paper,
          opened: (pixels: opened.pixels, paper: _paper!),
          onBegun: _begun.add,
          instead: {...widget.instead, ..._begun},
        );
      }
      if (!mounted || _isClosed) return;
      if (hand == null) return closing(context)();
      _hand = hand;
      if (widget.of case final of?) {
        return await _attach(hand, of.entry, told: of.told);
      }
      if (hand.draft case ReceiptDraft(:final day?, :final total?)) {
        final already = await desk.alreadyPaid(
          hand,
          day: day,
          total: total.abs(),
        );
        if (_isClosed) return;
        if (already.isNotEmpty) {
          return setState(() => _already = already);
        }
      }
      await _review(hand);
    } on PictureTooLarge {
      if (mounted) setState(() => _trouble = _Trouble.tooLarge);
    } on PdfLocked {
      if (mounted) setState(() => _trouble = _Trouble.password);
    } on PhotosLocked {
      if (mounted) setState(() => _trouble = _Trouble.locked);
      // The photo is still here: what went wrong is told, and can be tried
      // again.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      if (mounted) setState(() => _trouble = _Trouble.failed);
    }
  }

  Future<void> _review(ReceiptAtHand hand) =>
      replaceForm(context, EntryScreen(form: hand.form, receipt: hand));

  Future<void> _answer(Future<void> Function() answer) async {
    if (_isAnswering) return;
    _isAnswering = true;
    try {
      await tryToSave(context, answer);
    } finally {
      _isAnswering = false;
    }
  }

  /// The user says that the receipt is that of [it].
  Future<void> _isOf(PaidAlready it) async {
    final hand = _hand!;
    final part = it.part;
    if (part == null) return await _attach(hand, it.entry);
    // Both cards may be there, of one account even: the whole purchase on one
    // would count twice.
    final rest = hand.draft!.total!.abs() - part;
    final others = _already.where(
      (one) => one.part == rest && one.entry.id != it.entry.id,
    );
    for (final PaidAlready(entry: other) in others.toList()) {
      final (texts, today) = (context.texts, ref.read(todayProvider));
      final isBoth = await ask(
        context,
        title: texts.receiptAlready,
        body: (context) => texts.receiptBothAsk(
          other.payee ?? other.rawText ?? texts.kindExpense,
          context.money((other.foreign?.original ?? other.amount).abs()),
          context.dayInside(other.day, today: today),
        ),
        yes: texts.receiptBothYes,
        no: texts.receiptBothNo,
      );
      if (isBoth == null || !mounted || _isClosed) return;
      if (isBoth) return await _attach(hand, it.entry, isOneOfTwo: true);
    }
    await _review(hand.paidBy(it.entry, part));
  }

  /// The receipt goes with [entry], and nothing else changes.
  Future<void> _attach(
    ReceiptAtHand hand,
    Payment entry, {
    void Function(String)? told,
    bool isOneOfTwo = false,
  }) async {
    final (close, outside) = (closing(context), Navigator.of(context).context);
    await ref.read(receiptDeskProvider).attach(hand, entry);
    if (!mounted) return;
    final (texts, total) = (context.texts, hand.draft?.total?.abs());
    final paid = (entry.foreign?.original ?? entry.amount).abs();
    final said = isOneOfTwo
        ? texts.receiptAttachedBoth
        : total == null || total == paid
        ? texts.receiptAttached
        : texts.receiptAttachedOther(
            context.money(total, isTyped: true),
            context.money(paid),
          );
    close();
    if (told != null) return told(said);
    if (outside.mounted) tell(outside, said);
  }

  Future<void> _discard(String id) async {
    final (texts, close) = (context.texts, closing(context));
    final isSure = await confirm(
      context,
      title: texts.receiptDiscardTitle,
      body: texts.receiptDiscardBody,
      action: texts.receiptDiscard,
    );
    if (!isSure || !mounted) return;
    await ref.read(receiptDeskProvider).discard(id);
    close();
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final (opened, paper) = (_opened, _paper);
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: PageTitle(
          _already.isNotEmpty
              ? texts.receiptAlready
              : _isAsking
              ? texts.receiptOutline
              : texts.receiptTitle,
        ),
        actions: [if (_already.isNotEmpty) const AmountsEye()],
      ),
      body: SafeArea(
        child: switch (_trouble) {
          final trouble? => Message(
            sentence: switch (trouble) {
              _Trouble.notOpened => texts.receiptNotOpened,
              _Trouble.tooLarge => texts.receiptTooLarge,
              _Trouble.locked => texts.receiptLocked,
              _Trouble.failed => texts.receiptFailed,
              _Trouble.noPdf => texts.receiptFileNotOpened,
              _Trouble.password => texts.receiptPdfLocked,
              _Trouble.noAccount => texts.needsAccount,
            },
            actions: [
              if (trouble == _Trouble.noAccount)
                FilledButton(
                  onPressed: () async {
                    await openAccountForm(context);
                    if (mounted) await _work();
                  },
                  child: Text(texts.homeEmptyAction),
                ),
              if (trouble == _Trouble.locked || trouble == _Trouble.failed)
                FilledButton(
                  onPressed: () => unawaited(_work()),
                  child: Text(texts.receiptAgain),
                ),
              // One that fails each time would stay among the drafts for good.
              if (widget.id case final id? when trouble == _Trouble.failed)
                OutlinedButton(
                  onPressed: () => unawaited(_answer(() => _discard(id))),
                  child: Text(texts.receiptDiscard),
                ),
              if (widget.id == null && trouble != _Trouble.noAccount)
                OutlinedButton(
                  onPressed: () => addReceipt(
                    context,
                    isInstead: true,
                    instead: {...widget.instead, ..._begun},
                    of: widget.of,
                  ),
                  child: Text(
                    isPdf(widget.photo ?? Uint8List(0))
                        ? texts.receiptAnother
                        : texts.receiptRetake,
                  ),
                ),
            ],
          ),
          null when _already.isNotEmpty => AlreadyPaid(
            hand: _hand!,
            already: _already,
            onOther: () => unawaited(_answer(() => _review(_hand!))),
            onEntry: (it) => unawaited(_answer(() => _isOf(it))),
          ),
          null when _isAsking => PaperOutline(
            photo: opened!.pixels,
            paper: paper!,
            onChanged: (paper) => setState(() => _paper = paper),
            onRetake: () => addReceipt(
              context,
              isInstead: true,
              instead: {...widget.instead, ..._begun},
              of: widget.of,
            ),
            onDone: () {
              setState(() => _isAsking = false);
              unawaited(_work());
            },
          ),
          null => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LinearProgressIndicator(),
                  const SizedBox(height: 16),
                  Semantics(
                    liveRegion: true,
                    child: Text(texts.receiptReading),
                  ),
                ],
              ),
            ),
          ),
        },
      ),
    );
  }
}
