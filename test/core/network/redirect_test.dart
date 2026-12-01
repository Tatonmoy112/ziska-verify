import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/errors/app_exception.dart';
import 'package:ziska_verify/core/network/api_client.dart';
import 'package:ziska_verify/core/network/api_routes.dart';

/// TC-SEC-048 (docs/test-cases/11-security.md): the API never redirects,
/// so the app never follows a redirect: the access pass is never carried
/// to another address, and a 3xx is the generic error with its reference
/// (production audit P-69).
///
/// The real `dart:io` transport against a server on this computer's
/// loopback: no network, and the redirect is followed (or not) by the same
/// code as on a phone.
void main() {
  late HttpServer server;
  late List<String> asked;
  late List<String?> passes;

  /// How the server answers `me`: a 302 to `/elsewhere`, with or without a
  /// body.
  late void Function(HttpResponse response) redirect;

  setUp(() async {
    asked = [];
    passes = [];
    server = (await HttpServer.bind(InternetAddress.loopbackIPv4, 0))
      ..listen((request) async {
        asked.add(request.uri.path);
        passes.add(request.headers.value('authorization'));
        final response = request.response;
        if (request.uri.path.endsWith('/me')) {
          redirect(response);
        } else {
          response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(jsonEncode({'success': true, 'data': <String, Object?>{}}));
        }
        await response.close();
      });
  });

  tearDown(() => server.close(force: true));

  ApiClient client() {
    final root = 'http://${server.address.address}:${server.port}/v1/x/';
    final dio = Dio(DioFactory.options(root))
      ..options.headers['Authorization'] = 'Bearer access-1';
    return ApiClient(dio);
  }

  void plainRedirect(HttpResponse response) => response
    ..statusCode = HttpStatus.found
    ..headers.set(HttpHeaders.locationHeader, '/elsewhere');

  test('TC-SEC-048 normal: the clients are made not to follow', () {
    expect(DioFactory.options('https://a.example/').followRedirects, isFalse);
  });

  test('TC-SEC-048 edge: a 302 is not followed, and the pass goes '
      'nowhere else', () async {
    redirect = plainRedirect;

    await expectLater(
      client().get(ApiRoutes.me),
      throwsA(
        isA<InternalErrorException>().having(
          (e) => e.statusCode,
          'statusCode',
          HttpStatus.found,
        ),
      ),
    );
    expect(asked, ['/v1/x/me']);
    expect(passes, ['Bearer access-1']);
  });

  group('TC-SEC-048 worst: whatever the redirect carries', () {
    test('an error envelope keeps its reference', () async {
      redirect = (response) {
        plainRedirect(response);
        response
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode({
              'success': false,
              'message': 'Moved.',
              'error': {'code': 'moved', 'request_id': 'req-302'},
            }),
          );
      };

      await expectLater(
        client().get(ApiRoutes.me),
        throwsA(
          isA<InternalErrorException>().having(
            (e) => e.requestId,
            'requestId',
            'req-302',
          ),
        ),
      );
      expect(asked, ['/v1/x/me']);
    });

    test('an HTML page is the same generic error', () async {
      redirect = (response) {
        plainRedirect(response);
        response
          ..headers.contentType = ContentType.html
          ..write('<html>Moved</html>');
      };

      await expectLater(
        client().get(ApiRoutes.me),
        throwsA(isA<InternalErrorException>()),
      );
      expect(asked, ['/v1/x/me']);
    });
  });
}
