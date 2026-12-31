import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/ui/accounts/expiry_sheet.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

/// The limits of an account while they are typed (`LED-014`).
@immutable
final class LimitsTyped {
  const new({
    this.isOn = false,
    this.dayMost = const TypedAmount(),
    this.closed = const {},
    this.holidaysOf,
    this.beyond = BeyondLimit.stop,
    this.restId,
    this.onlyAt = '',
    this.expiry,
  });

  factory of(AccountLimits? limits, Currency currency) => switch (limits) {
    null => const LimitsTyped(),
    final limits => LimitsTyped(
      isOn: true,
      dayMost: switch (limits.dayMostMinor) {
        final most? => TypedAmount.of(Money(most, currency)),
        null => const TypedAmount(),
      },
      closed: limits.closedWeekdays,
      holidaysOf: limits.holidaysOf,
      beyond: limits.beyond,
      restId: limits.restAccountId,
      onlyAt: limits.onlyAt ?? '',
      expiry: limits.expiry,
    ),
  };

  final bool isOn;
  final TypedAmount dayMost;
  final Set<int> closed;
  final String? holidaysOf;
  final BeyondLimit beyond;
  final String? restId;

  /// The one place where its money works (`LED-015`), as it is typed.
  final String onlyAt;

  /// Until when what arrives there can be used.
  final ExpiryRule? expiry;

  /// Whether nothing limits the account yet.
  bool isEmptyIn(Currency currency) =>
      dayMost.money(currency).isZero &&
      closed.isEmpty &&
      holidaysOf == null &&
      onlyAt.trim().isEmpty &&
      expiry == null;

  /// Null when the account has none.
  AccountLimits? toLimits(Currency currency) {
    if (!isOn || isEmptyIn(currency)) return null;
    final most = dayMost.money(currency);
    return AccountLimits(
      beyond: beyond,
      dayMostMinor: most.isZero ? null : most.minor,
      closedWeekdays: closed,
      holidaysOf: holidaysOf,
      restAccountId: beyond == .rest ? restId : null,
      onlyAt: onlyAt.trim().isEmpty ? null : onlyAt.trim(),
      expiry: expiry,
    );
  }

  /// A French meal card: 25,00 € a day, neither on Sundays nor on public
  /// holidays (articles R3262-8 and R3262-10 of the code of work), and what is
  /// loaded in a year until the end of February of the next one.
  LimitsTyped mealCard() => copyWith(
    dayMost: TypedAmount.of(
      Money(2500, Currency.of('EUR')), // not shown: a code
      isKept: false,
    ),
    closed: const {DateTime.sunday},
    holidaysOf: () => Place.france.code,
    expiry: () => endOfFebruary,
  );

  LimitsTyped copyWith({
    bool? isOn,
    TypedAmount? dayMost,
    Set<int>? closed,
    String? Function()? holidaysOf,
    BeyondLimit? beyond,
    String? Function()? restId,
    String? onlyAt,
    ExpiryRule? Function()? expiry,
  }) => LimitsTyped(
    isOn: isOn ?? this.isOn,
    dayMost: dayMost ?? this.dayMost,
    closed: closed ?? this.closed,
    holidaysOf: holidaysOf == null ? this.holidaysOf : holidaysOf(),
    beyond: beyond ?? this.beyond,
    restId: restId == null ? this.restId : restId(),
    onlyAt: onlyAt ?? this.onlyAt,
    expiry: expiry == null ? this.expiry : expiry(),
  );
}

/// What limits an account, in its form: a most per day, the days it does not
/// work, the place where its money works, and what happens beyond.
class LimitsFields extends StatelessWidget {
  const new({
    required this.limits,
    required this.currency,
    required this.others,
    required this.rest,
    required this.place,
    required this.onChanged,
    super.key,
  });

  final LimitsTyped limits;
  final Currency currency;

  /// The accounts that can pay the rest.
  final List<Account> others;

  /// The one that was chosen, also when it cannot any more.
  final Account? rest;

  /// Of the field for the only place where its money works.
  final TextEditingController place;
  final ValueChanged<LimitsTyped> onChanged;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final most = limits.dayMost.money(currency);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(texts.accountLimits),
          subtitle: Text(texts.accountLimitsHelp),
          value: limits.isOn,
          onChanged: (isOn) => onChanged(limits.copyWith(isOn: isOn)),
        ),
        if (limits.isOn) ...[
          if (limits.isEmptyIn(currency) &&
              currency.code == Currency.of('EUR').code) // not shown: a code
            TextButton.icon(
              icon: const Icon(Icons.restaurant_outlined),
              label: Text(texts.accountMealCard),
              onPressed: () => onChanged(limits.mealCard()),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(texts.accountDayMost),
            subtitle: Text(
              most.isZero
                  ? texts.accountDayMostNone
                  : context.money(most, isTyped: !limits.dayMost.isKept),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final typed = await askAmount(
                context,
                title: texts.accountDayMost,
                currency: currency,
                start: limits.dayMost,
              );
              if (typed != null) onChanged(limits.copyWith(dayMost: typed));
            },
          ),
          FormTitle(texts.accountClosedDays),
          Chips(
            children: [
              for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                FilterChip(
                  showCheckmark: false,
                  label: ChipText(
                    toBeginningOfSentenceCase(context.weekday(day)),
                  ),
                  selected: limits.closed.contains(day),
                  onSelected: (isOn) => onChanged(
                    limits.copyWith(
                      closed: isOn
                          ? {...limits.closed, day}
                          : ({...limits.closed}..remove(day)),
                    ),
                  ),
                ),
              for (final country in holidayCountries)
                FilterChip(
                  showCheckmark: false,
                  label: ChipText(
                    texts.accountHolidays(context.placeName(Place.of(country))),
                  ),
                  selected: limits.holidaysOf == country,
                  onSelected: (isOn) => onChanged(
                    limits.copyWith(holidaysOf: () => isOn ? country : null),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: place,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [LengthLimitingTextInputFormatter(100)],
            decoration: InputDecoration(
              labelText: texts.accountOnlyAt,
              hintText: texts.accountOnlyAtHint,
              hintMaxLines: 3,
            ),
            onChanged: (text) => onChanged(limits.copyWith(onlyAt: text)),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(texts.accountExpiry),
            subtitle: Text(context.expiry(limits.expiry)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final picked = await pickExpiry(context, limits.expiry);
              if (picked != null) {
                onChanged(limits.copyWith(expiry: () => picked.rule));
              }
            },
          ),
          FormTitle(texts.accountBeyond),
          RadioGroup<BeyondLimit>(
            groupValue: limits.beyond,
            onChanged: (beyond) => onChanged(limits.copyWith(beyond: beyond)),
            child: Column(
              children: [
                RadioListTile(
                  contentPadding: EdgeInsets.zero,
                  value: BeyondLimit.stop,
                  title: Text(texts.beyondStop),
                ),
                RadioListTile(
                  contentPadding: EdgeInsets.zero,
                  value: BeyondLimit.rest,
                  enabled: others.isNotEmpty || rest != null,
                  title: Text(texts.beyondRest),
                  subtitle: others.isEmpty && rest == null
                      ? Text(texts.beyondRestNone)
                      : null,
                ),
              ],
            ),
          ),
          if (limits.beyond == .rest)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(texts.beyondRestAccount),
              subtitle: Text(switch (rest) {
                null => texts.gapAccount,
                final rest when others.any((one) => one.id == rest.id) =>
                  rest.title,
                final rest => texts.beyondRestGone(rest.title),
              }),
              trailing: const Icon(Icons.chevron_right),
              onTap: others.isEmpty
                  ? null
                  : () async {
                      final id = await pickAccount(
                        context,
                        accounts: others,
                        selected: rest?.id,
                      );
                      if (id != null) {
                        onChanged(limits.copyWith(restId: () => id));
                      }
                    },
            ),
        ],
      ],
    );
  }
}
