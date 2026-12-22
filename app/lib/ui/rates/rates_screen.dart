import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/rates/rate_field.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The currency to see everything in, the rates in use, and where they come
/// from (`CUR-002`, `SCR-022`).
class RatesScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final owner = ref.watch(ownerProvider);
    final (inUse, rates) = (
      ref.watch(currenciesInUseProvider),
      ref.watch(ratesProvider(today)),
    );
    if (inUse.hasError || rates.hasError || owner.hasError) {
      return Scaffold(
        appBar: AppBar(title: PageTitle(texts.ratesTitle)),
        body: Message(sentence: texts.notRead),
      );
    }
    final common = owner.value?.reportingCurrency;
    final others = [
      for (final currency in inUse.value ?? const <Currency>{})
        if (currency.code != common?.code) currency,
    ];
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.ratesTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (common != null)
            ListTile(
              title: Text(texts.commonCurrency),
              subtitle: Text(
                '${context.currencyName(common)}\n'
                '${texts.commonCurrencyHelp}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final picked = await pickCurrency(context, selected: common);
                if (picked == null || !context.mounted) return;
                final isSaved = await tryToSave(
                  context,
                  () => ref
                      .read(storeProvider)
                      .identity
                      .reportIn(picked, ref.read(changeProvider)()),
                );
                // Another pair may need rates that are not here yet.
                if (isSaved) ref.read(rateRefresherProvider).refresh().ignore();
              },
            ),
          _Section(texts.ratesInUse),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(others.isEmpty ? texts.ratesNone : texts.ratesPurpose),
          ),
          if (common != null)
            for (final currency in others)
              _RateTile(
                currency,
                into: common,
                rates: rates.value ?? const [],
                today: today,
              ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.add),
                label: Text(texts.rateAdd),
                onPressed: () => _type(context, others.firstOrNull, common),
              ),
            ),
          ),
          _Section(texts.sourcesTitle),
          for (final (provider, use) in [
            (FxProvider.bct, texts.sourceBctUse),
            (FxProvider.ecb, texts.sourceEcbUse),
            (FxProvider.blend, texts.sourceBlendUse),
          ])
            ListTile(
              title: Text(sourceName(texts, provider)),
              subtitle: Text(use),
            ),
        ],
      ),
    );
  }
}

Future<void> _type(BuildContext context, Currency? currency, Currency? into) =>
    openPage(context, RateForm(base: into, quote: currency), isForm: true);

class _Section extends StatelessWidget {
  const new(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: FormTitle(title),
  );
}

class _RateTile extends StatelessWidget {
  const new(
    this.currency, {
    required this.into,
    required this.rates,
    required this.today,
  });

  final Currency currency;
  final Currency into;
  final List<FxRate> rates;
  final Day today;

  @override
  Widget build(BuildContext context) {
    final rate = selectRate(from: currency, to: into, rates: rates, day: today);
    return rate == null
        ? ListTile(
            title: Text(context.currencyName(currency)),
            subtitle: Text(context.texts.rateMissing),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _type(context, currency, into),
          )
        : ListTile(
            title: Text(context.rate(currency, into, rate)),
            subtitle: Text(
              '${context.currencyName(currency)}\n'
              '${context.sourceAndDay(rate, today: today)}',
            ),
          );
  }
}

/// A rate typed by the user. It fills a gap and nothing else (`ENG-013` rule
/// 6), and the form says so.
class RateForm extends ConsumerStatefulWidget {
  const new({this.base, this.quote, super.key});

  final Currency? base;
  final Currency? quote;

  @override
  ConsumerState<RateForm> createState() => _RateFormState();
}

class _RateFormState extends ConsumerState<RateForm> with SavingForm {
  late Currency _base = widget.base ?? usualCurrencies.first;
  late Currency _quote =
      widget.quote ??
      usualCurrencies.firstWhere((currency) => currency.code != _base.code);
  Day? _day;
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save(Decimal value, Day day) async {
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    await saveAndClose(() async {
      await store.rates.type(
        FxRate(
          base: _base,
          quote: _quote,
          value: value,
          day: day,
          provider: FxProvider.user,
        ),
        change(),
      );
      await store.entries.settle(change());
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final day = _day ?? today;
    final value = parseRate(_text.text);
    final isPair = _base.code != _quote.code;
    Widget currency(
      String label,
      Currency currency,
      ValueChanged<Currency> onPicked,
    ) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(context.currencyName(currency)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final picked = await pickCurrency(context, selected: currency);
        if (picked != null) touch(() => onPicked(picked));
      },
    );
    return guarded(
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(texts.rateAdd),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Text(texts.rateAddHelp),
                    const SizedBox(height: 8),
                    currency(texts.rateBase, _base, (picked) => _base = picked),
                    currency(
                      texts.rateQuote,
                      _quote,
                      (picked) => _quote = picked,
                    ),
                    const SizedBox(height: 8),
                    RateField(
                      base: _base,
                      quote: _quote,
                      controller: _text,
                      onChanged: (_) => touch(() {}),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(texts.rateDay),
                      subtitle: Text(context.day(day, today: today)),
                      trailing: const Icon(Icons.event_outlined),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime(day.year, day.month, day.day),
                          firstDate: DateTime(1990),
                          lastDate: DateTime(
                            today.year,
                            today.month,
                            today.day,
                          ),
                        );
                        if (picked != null) touch(() => _day = dayOf(picked));
                      },
                    ),
                  ],
                ),
              ),
              SaveBar(
                onSave: value == null || !isPair || isSaving
                    ? null
                    : () => _save(value, day),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
