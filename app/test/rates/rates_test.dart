import 'package:engines/engines.dart';
import 'package:expense_manager/platform/rate_client.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'network.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');

RateRequest request({
  FxProvider provider = FxProvider.bct,
  List<String> quotes = const ['TND'],
}) => RateRequest(
  provider: provider,
  base: eur,
  quotes: [for (final code in quotes) Currency.of(code)],
  from: Day(2026, 12, 8),
  to: Day(2026, 12, 22),
);

void main() {
  group('the door', () {
    Future<Response> through(String address, [Client? behind]) =>
        Door(behind ?? MockClient((_) async => Response('ok', 200)))
            .get(Uri.parse(address));

    test('opens for the rates and for nothing else', () async {
      expect(contactedHosts, ['api.frankfurter.dev']);
      expect(
        (await through('https://api.frankfurter.dev/v2/rates')).statusCode,
        200,
      );
      for (final wrong in [
        'http://api.frankfurter.dev/v2/rates',
        'https://frankfurter.dev/',
        'https://api.frankfurter.dev.example.com/',
        'https://example.com/api.frankfurter.dev',
        'https://api.frankfurter.dev@example.com/',
      ]) {
        expect(
          () => through(wrong),
          throwsA(isA<ClientException>()),
          reason: wrong,
        );
      }
    });

    test('follows nobody', () async {
      late bool follows;
      final answer = await through(
        'https://api.frankfurter.dev/v2/rates',
        MockClient((request) async {
          follows = request.followRedirects;
          return Response('', 302, headers: {'location': 'https://a.b/'});
        }),
      );
      expect((follows, answer.statusCode), (false, 302));
    });
  });

  group('a question', () {
    test('holds currencies, a bank and days', () {
      expect(
        '${RateClient.addressOf(request())}',
        'https://api.frankfurter.dev/v2/rates?base=EUR&quotes=TND'
            '&from=2026-12-08&to=2026-12-22&providers=BCT',
      );
      final blend = RateClient.addressOf(
        request(provider: FxProvider.blend, quotes: ['XOF', 'MAD']),
      );
      expect(blend.queryParameters.keys, ['base', 'quotes', 'from', 'to']);
      expect(blend.queryParameters['quotes'], 'XOF,MAD');
    });

    test('without a good answer is no answer, never an error', () async {
      Future<RateAnswer> answered(Future<Response> Function(Uri) answer) =>
          RateClient(RecordingNetwork()..answer = answer).ask(request());
      expect(
        await RateClient(RecordingNetwork()).ask(request()),
        isA<NoAnswer>(),
      );
      for (final (status, body) in [
        (302, ''),
        (404, '[]'),
        (500, 'x'),
        (200, '<html>'),
        (200, '{"message":"hello"}'),
        (200, '[{"date":"2026-12-18","base":"USD","quote":"TND","rate":3}]'),
      ]) {
        expect(
          await answered((_) async => Response(body, status)),
          isA<NoAnswer>(),
          reason: '$status $body',
        );
      }
      expect(
        await answered((_) async => Response('{"message":"no"}', 422)),
        isA<NoProvider>(),
      );
    });
  });

  group('the rates', () {
    late Store store;
    late RecordingNetwork network;
    late DateTime now;

    RateRefresher refresher() => RateRefresher(
      store: store,
      client: RateClient(network),
      clock: () => now,
      change: testChange,
    );

    setUp(() async {
      store = memoryStore();
      addTearDown(store.close);
      await fillLedger(store);
      network = RecordingNetwork();
      now = testNow;
    });

    test('are asked once a day, and convert without a connection', () async {
      network.answer = ratesOf({'EURTND': '3.3353'}, ['2026-12-18']);
      final first = refresher();
      await first.refresh();
      await first.refresh();
      expect(network.asked, hasLength(1));
      // The app is started again.
      await refresher().refresh();
      expect(network.asked, hasLength(1));

      // The table of the day before is out in the afternoon.
      now = DateTime.utc(2026, 12, 22, 17);
      await refresher().refresh();
      expect(network.asked, hasLength(2));
      expect(network.asked.last.queryParameters['from'], '2026-12-11');

      network.answer = null;
      final rates = await store.rates.on(Day(2026, 12, 25));
      final found = convert(
        Money(1000, eur),
        tnd,
        rates: rates,
        day: Day(2026, 12, 25),
      ) as Converted;
      expect(found.money, Money(33353, tnd));
      expect(found.rate!.day, Day(2026, 12, 18));
    });

    test('are asked again at the next start when there was no '
        'connection', () async {
      final first = refresher();
      await first.refresh();
      expect(network.asked, hasLength(1));
      network.answer = ratesOf({'EURTND': '3.3353'}, ['2026-12-18']);
      await first.refresh();
      expect(await store.rates.held(now), hasLength(1));
    });

    test('nobody publishes are asked once', () async {
      network.answer = (_) async => Response('{"message":"no"}', 422);
      final one = refresher();
      await one.refresh();
      await one.refresh();
      expect(network.asked, hasLength(1));
      expect(await store.rates.held(now), isEmpty);
    });

    test('of a currency being typed come at once, back to its day', () async {
      network.answer = ratesOf(
        {'EURTND': '3.3', 'USDTND': '3', 'EURUSD': '1.1'},
        ['2026-12-18'],
      );
      await refresher().refresh(
        also: Currency.of('USD'),
        day: Day(2026, 11, 20),
      );
      expect([
        for (final asked in network.asked) asked.queryParameters['from'],
      ], everyElement('2026-11-10'));
      expect(network.asked, hasLength(3));
      expect(await store.rates.held(now), hasLength(3));
    });

    test('settle what was waiting for them', () async {
      final account =
          (await store.accounts.watchBalances(testDay).first).first.account;
      final [id] = await store.entries.save([
        Payment(
          accountId: account.id!,
          day: Day(2026, 12, 20),
          amount: Money.zero(eur),
          splits: [Split(amount: Money.zero(eur))],
          foreign: ForeignAmount(
            original: Money(-33353, tnd),
            status: FxStatus.unconverted,
          ),
        ),
      ], testChange());
      network.answer = ratesOf({'EURTND': '3.3353'}, ['2026-12-18']);
      await refresher().refresh();
      final settled = (await store.entries.read(id))! as Payment;
      expect(settled.amount, Money(-1000, eur));
      expect(settled.foreign!.status, FxStatus.estimated);
    });
  });
}
