import 'dart:async';
import 'dart:typed_data';

import 'package:expense_manager/lock/gate.dart';
import 'package:expense_manager/platform/receipt_pictures.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/receipts/receipt_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the photo of a receipt that the phone kept while it closed the app to
/// make room for the camera (`CAP-007` acceptance 9), once the lock is open.
/// When none came back, says so.
class PhotoDesk extends ConsumerStatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<PhotoDesk> createState() => _PhotoDeskState();
}

/// None while the lock stands before it.
final _toReadProvider = Provider<Uint8List?>(
  (ref) =>
      ref.watch(gateProvider) == .open ? ref.watch(photoWaitingProvider) : null,
);

final _isLostProvider = Provider<bool>(
  (ref) => ref.watch(gateProvider) == .open && ref.watch(photoLostProvider),
);

class _PhotoDeskState extends ConsumerState<PhotoDesk> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(_toReadProvider, (_, photo) {
      if (photo == null) return;
      // Once the page is there: it opens another one over itself.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // It may have closed again: the photo waits for the next time.
        if (!mounted || ref.read(_toReadProvider) == null) return;
        final photo = ref.read(photoWaitingProvider.notifier).take()!;
        unawaited(openPage(context, ReceiptScreen(photo), isForm: true));
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }, fireImmediately: true);
    ref.listenManual(_isLostProvider, (_, isLost) {
      if (!isLost) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !ref.read(_isLostProvider)) return;
        ref.read(photoLostProvider.notifier).forget();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.texts.receiptPhotoLost)));
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
