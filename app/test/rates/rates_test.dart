import 'dart:async';
import 'dart:io';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/network.dart';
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

/// Takes the question and never answers.
final class _Silent extends BaseClient {
  bool isCut = false;

  @override
  Future<StreamedResponse> send(BaseRequest request) {
    final trigger = (request as Abortable).abortTrigger!;
    unawaited(trigger.then((_) => isCut = true));
    return Completer<StreamedResponse>().future;
  }
}

/// Answers without an end.
final class _Endless extends BaseClient {
  int sent = 0;
  bool isCut = false;

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    Stream<List<int>> body() async* {
      try {
        while (sent < 64 << 20) {
          sent += 1 << 20;
          yield List.filled(1 << 20, 0x20);
        }
      } finally {
        isCut = true;
      }
    }

    return StreamedResponse(body(), 200);
  }
}

void main() {
  group('the door', () {
    Future<Response> through(String address, [Client? behind]) =>
        Door(behind ?? MockClient((_) async => Response('ok', 200)))
            .get(Uri.parse(address));

    test('opens for the rates and for nothing else', () async {
      expect(
        [for (final host in AppHost.values) host.address],
        ['api.frankfurter.dev', 'www.googleapis.com'],
      );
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
        await answered((_) => throw const HandshakeException('who?')),
        isA<NoConnection>(),
      );
      expect(
        await RateClient(RecordingNetwork()).ask(request()),
        isA<NoConnection>(),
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

    testWidgets('that stays silent is given up, and cut', (tester) async {
      final network = _Silent();
      RateAnswer? answer;
      unawaited(
        RateClient(network).ask(request()).then((given) => answer = given),
      );
      await tester.pump(const Duration(seconds: 19));
      expect((answer, network.isCut), (null, false));
      await tester.pump(const Duration(seconds: 2));
      expect(answer, isA<NoConnection>());
      expect(network.isCut, isTrue);
    });

    test('whose answer never ends is cut', () async {
      final network = _Endless();
      expect(await RateClient(network).ask(request()), isA<NoAnswer>());
      expect(network.sent, lessThan(20 << 20));
      expect(network.isCut, isTrue);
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
      change: () =>
          Change(at: now.toUtc(), today: dayOf(now), newId: testChange().newId),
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

    Future<void> buyIn(List<String> codes) async {
      final account =
          (await store.accounts.watchBalances(testDay).first).first.account;
      await store.entries.save([
        for (final code in codes)
          Payment(
            accountId: account.id!,
            day: Day(2026, 12, 18),
            amount: Money.zero(eur),
            splits: [Split(amount: Money.zero(eur))],
            foreign: ForeignAmount(
              original: Money(-33353, Currency.of(code)),
              status: FxStatus.unconverted,
            ),
          ),
      ], testChange());
    }

    test('are asked for once when there is no connection, whatever the '
        'currencies', () async {
      await buyIn(['USD', 'MAD', 'CHF']);
      await refresher().refresh();
      expect(network.asked, hasLength(1));
    });

    test('that came stay when a later question breaks', () async {
      await buyIn(['TND', 'USD']);
      final good = ratesOf({'EURTND': '3.3353'}, ['2026-12-18']);
      network.answer = (address) async => network.asked.length > 1
          // What a hotel does before one has signed in.
          ? throw const HandshakeException('not who it says')
          : await good(address);
      await refresher().refresh();
      expect(network.asked, hasLength(2));
      final listed = await store.entries.watchLatest(limit: 99).first;
      expect(
        [
          for (final entry in listed)
            if (entry case Payment(:final foreign?)) foreign.status.name,
        ]..sort(),
        ['estimated', 'unconverted'],
      );
    });

    test('share the time that was given', () async {
      await buyIn(['TND', 'USD']);
      const slow = Duration(milliseconds: 200);
      network.answer = (_) => Future.delayed(slow, () => Response('[]', 200));
      final one = refresher();
      await one.refresh(within: slow * 1.5);
      expect(network.asked, hasLength(2));
      // The second one was cut, so it is asked again.
      await one.refresh();
      expect(network.asked.length, greaterThan(2));
    });

    test('of one bank are asked when another one answers '
        'nonsense', () async {
      await buyIn(['TND', 'USD']);
      network.answer = (_) async => Response('busy', 503);
      await refresher().refresh();
      expect(network.asked, hasLength(3));
    });

    test('are asked again in the evening by an app that stayed '
        'open', () async {
      // In the morning the table of yesterday is not out yet.
      network.answer = ratesOf({'EURTND': '3.3353'}, ['2026-12-18']);
      final open = refresher();
      for (final (day, hour, minute, questions) in [
        (21, 9, 0, 1),
        (22, 9, 0, 2),
        (22, 9, 30, 2),
        (22, 17, 0, 3),
        (22, 17, 30, 3),
        // The table is late.
        (22, 19, 59, 3),
        (22, 20, 0, 4),
      ]) {
        now = DateTime.utc(2026, 12, day, hour, minute);
        await open.refresh();
        expect(network.asked, hasLength(questions), reason: '$now');
      }
    });

    test('are asked again once a clock that ran ahead is set right', () async {
      // No table comes, so it is the same question each time.
      network.answer = ratesOf({}, []);
      final open = refresher();
      for (final (hour, questions) in [(22, 1), (17, 2), (18, 2)]) {
        now = DateTime.utc(2026, 12, 22, hour);
        await open.refresh();
        expect(network.asked, hasLength(questions), reason: '$now');
      }
    });

    test('nobody publishes are asked once', () async {
      network.answer = (_) async => Response('{"message":"no"}', 422);
      final one = refresher();
      await one.refresh();
      await one.refresh();
      expect(network.asked, hasLength(1));
      expect(await store.rates.held(now), isEmpty);
    });

    test('no table holds are asked once too', () async {
      network.answer = ratesOf({}, []);
      final one = refresher();
      await one.refresh();
      await one.refresh();
      expect(network.asked, hasLength(1));
    });

    test('are asked once by two who want them at the same time', () async {
      network.answer = ratesOf({'EURTND': '3.3353'}, ['2026-12-18']);
      final one = refresher();
      await (one.refresh(), one.refresh()).wait;
      expect(network.asked, hasLength(1));
    });

    test('are not kept in a ledger that came back meanwhile', () async {
      final rows = (await store.backup.read(testChange())).rows!;
      final answer = ratesOf({'EURTND': '3.3353'}, ['2026-12-18']);
      network.answer = (uri) async {
        await store.backup.restore(
          rows,
          madeAt: testNow,
          size: 1,
          change: testChange(),
        );
        return await answer(uri);
      };
      final one = refresher();
      await one.refresh();
      expect(await store.rates.held(now), isEmpty);
      // The question was not answered for this one.
      network.answer = answer;
      await one.refresh();
      expect(network.asked, hasLength(2));
      expect(await store.rates.held(now), hasLength(1));
    });

    test('are given up without an error when the ledger closes', () async {
      final one = refresher();
      await store.close();
      await expectLater(one.refresh(), completes);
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
