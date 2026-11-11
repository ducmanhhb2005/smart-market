import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/auth/session_controller.dart';
import 'package:smart_market/core/state/mutation.dart';

/// Signs in. On success the router leaves the login screen by itself.
final loginMutation = mutationProvider<LoginRequest, void>(
  (ref, dto) => ref.read(sessionControllerProvider.notifier).login(dto),
  name: 'loginMutation',
);

/// Creates the account; signs in unless it waits for email verification.
final registerMutation = mutationProvider<RegisterRequest, RegisterResponse>(
  (ref, dto) => ref.read(sessionControllerProvider.notifier).register(dto),
  name: 'registerMutation',
);
