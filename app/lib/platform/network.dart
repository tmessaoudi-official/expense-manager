import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart';

/// Every host the app may contact (docs/spec/06-architecture.md §7). The page
/// that lists them is drawn from this.
enum AppHost {
  /// The rates of the central banks, all in one format.
  rates('api.frankfurter.dev'),

  /// The Google Drive of the user, for sealed backups, once they connected it.
  drive('www.googleapis.com');

  new(this.address);

  final String address;
}

/// The only network client of the app. A test puts a recording one here.
final networkProvider = Provider<BaseClient>((ref) {
  final client = Client();
  ref.onDispose(client.close);
  return Door(client);
});

/// Lets a request through to an [AppHost] only, encrypted, and never follows an
/// answer that sends it elsewhere.
final class Door extends BaseClient {
  new(this._client);

  final Client _client;

  @override
  Future<StreamedResponse> send(BaseRequest request) {
    if (request.url.scheme != 'https' ||
        !AppHost.values.any((one) => one.address == request.url.host)) {
      throw ClientException(
        'Not a host of this app', // not shown: caught by the clients
        request.url,
      );
    }
    return _client.send(request..followRedirects = false);
  }

  @override
  void close() => _client.close();
}
