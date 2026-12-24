import 'dart:async';

import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A save that lasts as long as the test wants.
late Completer<void> saving;
late int saves;

class _Form extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> with SavingForm {
  @override
  Widget build(BuildContext context) => guarded(
    Scaffold(
      appBar: AppBar(leading: const CloseButton()),
      body: Column(
        children: [
          const Text('the form'),
          TextButton(onPressed: () => touch(() {}), child: const Text('type')),
          TextButton(
            // Never disabled, as when two taps come before a frame.
            onPressed: () => saveAndClose(() {
              saves++;
              return saving.future;
            }),
            child: const Text('save'),
          ),
        ],
      ),
    ),
  );
}

void main() {
  /// Three screens: the first, the one under the form, and the form.
  Future<void> open(WidgetTester tester) async {
    // Made here: the clock of a test runs only what was made under it.
    saving = Completer();
    saves = 0;
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Text('first'),
        ),
      ),
    );
    final first = tester.element(find.text('first'));
    unawaited(openPage(first, const Scaffold(body: Text('under'))));
    await tester.pumpAndSettle();
    unawaited(
      openPage(tester.element(find.text('under')), const _Form(), isForm: true),
    );
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  testWidgets('two taps save once', (tester) async {
    await open(tester);
    await tester.tap(find.text('save'));
    await tester.tap(find.text('save'));
    saving.complete();
    await tester.pumpAndSettle();
    expect(saves, 1);
    expect(find.text('under'), findsOneWidget);
  });

  testWidgets('back while it saves waits, and closes nothing under it', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('type'));
    await tester.pump();
    await tester.tap(find.text('save'));
    await tester.pump();
    await back(tester);
    expect(find.text('the form'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    saving.complete();
    await tester.pumpAndSettle();
    expect(find.text('under'), findsOneWidget);
  });

  testWidgets('back while it saves loses nothing when that fails', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('save'));
    await tester.pump();
    await back(tester);
    saving.completeError(StateError('no room'));
    await tester.pumpAndSettle();
    expect(find.text('the form'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('a form with another page over it closes alone', (tester) async {
    await open(tester);
    await tester.tap(find.text('save'));
    await tester.pump();
    unawaited(
      openPage(tester.element(find.text('the form')), const Text('over')),
    );
    await tester.pumpAndSettle();
    saving.complete();
    await tester.pumpAndSettle();
    expect(find.text('over'), findsOneWidget);
    await back(tester);
    expect(find.text('under'), findsOneWidget);
  });

  testWidgets('a save that fails leaves the form, and can be tried again', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('save'));
    saving.completeError(StateError('full'));
    await tester.pumpAndSettle();
    expect(find.text('the form'), findsOneWidget);
    saving = Completer()..complete();
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(saves, 2);
    expect(find.text('the form'), findsNothing);
  });
}
