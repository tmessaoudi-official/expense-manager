import 'dart:async';
import 'dart:convert';
import 'dart:io' show IOException;
import 'dart:typed_data' show BytesBuilder;

import 'package:engines/engines.dart';
import 'package:expense_manager/platform/network.dart';
import 'package:http/http.dart';

/// What came back from the service.
sealed class RateAnswer {
  const new();
}

final class Rates extends RateAnswer {
  const new(this.rates);

  final List<DatedRate> rates;
}

/// The service does not know one of these currencies: asking again changes
/// nothing.
final class NoProvider extends RateAnswer {
  const new();
}

/// The service was not reached: the next question would not reach it either.
final class NoConnection extends RateAnswer {
  const new();
}

/// An answer that makes no sense. Another day, perhaps.
final class NoAnswer extends RateAnswer {
  const new();
}

final class RateClient {
  const new(this._network);

  final BaseClient _network;

  /// How long an answer is waited for.
  static const patience = Duration(seconds: 20);

  /// Twenty years of one bank are a third of a mebibyte.
  static const int _room = 8 << 20;

  Future<RateAnswer> ask(
    RateRequest request, {
    Duration within = patience,
  }) async {
    // Waiting no longer does not stop a request: this does.
    final cut = Completer<void>();
    try {
      final (:status, :body) = await _get(
        AbortableRequest('GET', addressOf(request), abortTrigger: cut.future),
      ).timeout(within);
      return switch (status) {
        200 => Rates(readRates(request, body)),
        422 => const NoProvider(),
        _ => const NoAnswer(),
      };
    } on ClientException {
      return const NoConnection();
    } on TimeoutException {
      return const NoConnection();
    } on IOException {
      // An encrypted connection that is refused is no ClientException.
      return const NoConnection();
    } on FormatException {
      return const NoAnswer();
    } finally {
      cut.complete();
    }
  }

  Future<({int status, String body})> _get(BaseRequest request) async {
    final answer = await _network.send(request);
    final bytes = BytesBuilder(copy: false);
    await for (final part in answer.stream) {
      bytes.add(part);
      if (bytes.length > _room) {
        throw const FormatException('Far too long'); // not shown: caught
      }
    }
    return (status: answer.statusCode, body: utf8.decode(bytes.takeBytes()));
  }

  /// Currencies, a provider and days: nothing else ever leaves the phone.
  static Uri addressOf(RateRequest request) =>
      Uri.https(AppHost.rates.address, '/v2/rates', {
        'base': request.base.code,
        'quotes': [for (final quote in request.quotes) quote.code].join(','),
        'from': '${request.from}',
        'to': '${request.to}',
        // Without one the service blends all it knows.
        if (request.provider != FxProvider.blend)
          'providers': request.provider.name.toUpperCase(),
      });
}
