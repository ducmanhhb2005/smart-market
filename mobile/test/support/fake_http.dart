import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Answers a request in tests. Throw a [DioException] to simulate network
/// failures.
typedef FakeHandler = Future<ResponseBody> Function(RequestOptions options);

/// A dio adapter that never touches the network (TEST-7).
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.handler);

  FakeHandler handler;

  /// Every request received, in order.
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

/// A JSON response with [status].
Future<ResponseBody> jsonResponse(Object? body, {int status = 200}) async {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

/// A backend error body `{statusCode, code, message, timestamp}`.
Future<ResponseBody> errorResponse(
  int status, {
  String? code,
  Object? message,
}) {
  return jsonResponse({
    'statusCode': status,
    'code': ?code,
    'message': ?message,
    'timestamp': '2026-11-11T00:00:00.000Z',
  }, status: status);
}

/// A dio with [adapter] and the test base URL.
Dio fakeDio(FakeHttpAdapter adapter) {
  return Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
    ..httpClientAdapter = adapter;
}
