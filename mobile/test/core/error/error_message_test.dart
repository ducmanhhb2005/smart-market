import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/error/error_message.dart';
import 'package:smart_market/core/network/api_exception.dart';
import 'package:smart_market/core/state/active_group.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';

import '../../support/test_app.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async => l10n = await loadL10n());

  test('maps each error type to a specific message', () {
    final cases = <Object, String>{
      const NetworkException(): l10n.errorNetwork,
      const RequestTimeoutException(): l10n.errorTimeout,
      const UnauthorizedException(code: ApiErrorCodes.invalidCredentials):
          l10n.errorInvalidCredentials,
      const UnauthorizedException(code: ApiErrorCodes.unauthorized):
          l10n.errorSessionExpired,
      const ForbiddenException(): l10n.errorForbidden,
      const NotFoundException(): l10n.errorNotFound,
      const ConflictException(): l10n.errorConflict,
      const BadRequestException(): l10n.errorBadRequest,
      const ServerException(): l10n.errorServer,
      const UnexpectedStatusException(statusCode: 429): l10n.errorServer,
      const InvalidResponseException(): l10n.errorInvalidResponse,
      const CancelledException(): l10n.errorCancelled,
      const NoActiveGroupException(): l10n.errorNoActiveGroup,
      StateError('bug'): l10n.errorUnknown,
    };
    for (final MapEntry(key: error, value: message) in cases.entries) {
      expect(errorMessageOf(error, l10n), message, reason: '$error');
    }
  });

  test('byCode overrides the default for that backend code', () {
    const error = ConflictException(code: ApiErrorCodes.conflict);

    expect(
      errorMessageOf(
        error,
        l10n,
        byCode: {ApiErrorCodes.conflict: 'Trùng email'},
      ),
      'Trùng email',
    );
    expect(
      errorMessageOf(error, l10n, byCode: {'OTHER': 'x'}),
      l10n.errorConflict,
    );
  });

  test('never exposes the raw backend message', () {
    const error = ServerException(message: 'TypeError at line 42');

    expect(errorMessageOf(error, l10n), isNot(contains('TypeError')));
  });
}
