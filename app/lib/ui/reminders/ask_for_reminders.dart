import 'dart:async';

import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/phone_reminders.dart';
import 'package:expense_manager/reminders/reminders.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Says why before the phone asks, once: a phone asks its own question only so
/// often. The first thing that reminds of itself is saved when this comes, so
/// the form that saved it is gone: its [navigator] stays.
Future<void> askForReminders(
  NavigatorState navigator,
  ProviderContainer container,
) async {
  final settings = container.read(storeProvider).settings;
  try {
    if (await settings.read(.remindersAsked) != null) return;
    final allowed = await container.read(phoneRemindersProvider).allowed();
    if (allowed.toShow || !navigator.mounted) return;
    await settings.write(
      .remindersAsked,
      'yes', // not shown: the value of the setting
      now: container.read(clockProvider)().toUtc(),
    );
    // What was saved is saved. The page of the reminders says the rest.
  } on Exception {
    return;
  }
  if (!navigator.mounted) return;
  final texts = navigator.context.texts;
  final isWanted = await ask(
    navigator.context,
    title: texts.remindersAsk,
    body: (context) => context.texts.remindersAskBody,
    yes: texts.remindersAskYes,
    no: texts.remindersAskLater,
  );
  if (isWanted ?? false) {
    await _tell(container, (phone) => phone.askToShow());
  }
}

/// The user wants them shown. A phone that was told no too often says nothing
/// more: its own page is left. It does not tell whether it asked, so that page
/// comes after a no as well.
Future<void> allowReminders(ProviderContainer container) =>
    _tell(container, (phone) async {
      await phone.askToShow();
      if (!(await phone.allowed()).toShow) await phone.openSettings();
    });

/// They may ring at their hour.
Future<void> allowExactReminders(ProviderContainer container) =>
    _tell(container, (phone) => phone.askToBeExact());

Future<void> _tell(
  ProviderContainer container,
  Future<void> Function(PhoneReminders phone) act,
) async {
  try {
    await act(container.read(phoneRemindersProvider));
  } on PlatformException {
    // It stays as it is, and the page goes on saying so.
  }
  container.invalidate(remindersAllowedProvider);
  if (container.read(startViewProvider) == .ready) {
    unawaited(container.read(reminderKeeperProvider.notifier).settle());
  }
}
