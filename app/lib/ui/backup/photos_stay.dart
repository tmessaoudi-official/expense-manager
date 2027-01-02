import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Once a photo is kept, a file that leaves the phone says that it has none.
class PhotosStay extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(hasPhotosProvider).value ?? false
      ? Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(context.texts.photosStay),
        )
      : const SizedBox.shrink();
}
