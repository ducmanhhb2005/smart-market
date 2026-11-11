import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/auth/session_controller.dart';
import 'package:smart_market/core/state/mutation.dart';

/// Signs in. On success the router leaves the login screen by itself.
final loginMutation = mutationProvider<LoginRequest, void>(
  (ref, dto) => ref.read(sessionControllerProvider.notifier).login(dto),
  name: 'loginMutation',
);

/// Creates the account and signs in with it.
final registerMutation = mutationProvider<RegisterRequest, void>(
  (ref, dto) => ref.read(sessionControllerProvider.notifier).register(dto),
  name: 'registerMutation',
);
