import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:songbook/core/api/api_client.dart';

void main() {
  test('a bare host:port is treated as http', () async {
    Uri? requested;
    final client = ApiClient(
      baseUrl: '127.0.0.1:8787/',
      client: MockClient((request) async {
        requested = request.url;
        return http.Response('{}', 200);
      }),
    );

    expect(await client.health(), isTrue);
    expect(requested, isNotNull);
    expect(requested!.scheme, 'http');
    expect(requested!.host, '127.0.0.1');
    expect(requested!.port, 8787);
    expect(requested!.path, '/health');
  });

  test('an explicit https URL is left untouched', () async {
    Uri? requested;
    final client = ApiClient(
      baseUrl: 'https://api.example.com/',
      client: MockClient((request) async {
        requested = request.url;
        return http.Response('{}', 200);
      }),
    );

    await client.health();
    expect(requested!.scheme, 'https');
    expect(requested!.host, 'api.example.com');
  });
}
