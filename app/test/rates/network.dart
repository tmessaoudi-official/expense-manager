import 'dart:convert';

import 'package:http/http.dart';

/// Stands for the network in every test. It keeps the addresses it was asked,
/// and answers what the test says: nothing at first, like a phone without a
/// connection.
final class RecordingNetwork extends BaseClient {
  final List<Uri> asked = [];
  Future<Response> Function(Uri address)? answer;

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    asked.add(request.url);
    final answer = this.answer;
    if (answer == null) throw ClientException('no connection', request.url);
    final response = await answer(request.url);
    return StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  }
}

/// Answers any question with [rates], by pair such as "EURTND", on each of
/// [days].
Future<Response> Function(Uri) ratesOf(
  Map<String, String> rates,
  List<String> days,
) => (address) async {
  final Uri(queryParameters: asked) = address;
  final base = asked['base']!;
  final rows = [
    for (final day in days)
      if (day.compareTo(asked['from']!) >= 0 &&
          day.compareTo(asked['to']!) <= 0)
        for (final quote in asked['quotes']!.split(','))
          if (rates['$base$quote'] case final rate?)
            {'date': day, 'base': base, 'quote': quote, 'rate': rate},
  ];
  // The service writes its rates as numbers.
  final body = jsonEncode(rows).replaceAllMapped(
    RegExp('"rate":"([^"]+)"'),
    (match) => '"rate":${match[1]}',
  );
  return Response(body, 200);
};
