import 'dart:async';
import 'dart:convert';
import 'dart:io' show IOException;
import 'dart:typed_data' show BytesBuilder;

import 'package:engines/engines.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart';

/// Every host the app may contact (docs/spec/06-architecture.md §7). The page
/// that lists them is drawn from this.
const List<String> contactedHosts = [_frankfurter];

/// The rates of the central banks, all in one format.
const _frankfurter = 'api.frankfurter.dev';

/// The only network client of the app. A test puts a recording one here.
final networkProvider = Provider<BaseClient>((ref) {
  final client = Client();
  ref.onDispose(client.close);
  return Door(client);
});

/// Lets a request through to a [contactedHosts] only, encrypted, and never
/// follows an answer that sends it elsewhere.
final class Door extends BaseClient {
  new(this._client);

  final Client _client;

  @override
  Future<StreamedResponse> send(BaseRequest request) {
    if (request.url.scheme != 'https' ||
        !contactedHosts.contains(request.url.host)) {
      throw ClientException(
        'Not a host of this app', // not shown: caught by [RateClient]
        request.url,
      );
    }
    return _client.send(request..followRedirects = false);
  }

  @override
  void close() => _client.close();
}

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
      Uri.https(_frankfurter, '/v2/rates', {
        'base': request.base.code,
        'quotes': [for (final quote in request.quotes) quote.code].join(','),
        'from': '${request.from}',
        'to': '${request.to}',
        // Without one the service blends all it knows.
        if (request.provider != FxProvider.blend)
          'providers': request.provider.name.toUpperCase(),
      });
}
