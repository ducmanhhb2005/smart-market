/// HTTP layer: client, errors and JSON helpers (HTTP-1..11).
library;

// Request cancellation is part of this layer's API (HTTP-1): import it from
// here, not from dio.
export 'package:dio/dio.dart' show CancelToken;

export 'api_exception.dart';
export 'http_client.dart';
export 'http_client_provider.dart';
export 'json.dart';
export 'paginated.dart';
