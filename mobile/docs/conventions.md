# Mobile conventions

Rules for all code in `mobile/` (Flutter app). Every merge request diff is reviewed against this file.

- Each rule has an ID (e.g. `STATE-3`) so review comments can cite it.
- **MUST** rules block a merge. **SHOULD** rules are expected; deviations need a reason in the MR description or a code comment.
- When a convention changes, update this file in the same MR. A rule that describes core code (`lib/core/`, `lib/ui/`) is updated by the MR that adds or changes that code.

---

## 1. General (GEN)

| ID | Level | Rule |
|---|---|---|
| GEN-1 | MUST | Changes stay inside `mobile/`. Backend (`api/`) or web (`web/`) changes go in their own MR. |
| GEN-2 | MUST | Every check in **Review configuration** passes: format, analyze, generated code up to date, tests, debug build. |
| GEN-3 | MUST | Flutter, Dart and package APIs follow the docs for the versions in `pubspec.lock`, not older versions. No deprecated APIs (`flutter analyze` reports them). |
| GEN-4 | MUST | No secrets, tokens, credentials or private keys in code, assets or `env/*.json` files that are committed. |
| GEN-5 | MUST | No commented-out code, `print`/`debugPrint`, or leftover debug code. Logging goes through the app logger in `lib/core/`. |
| GEN-6 | SHOULD | Comments explain *why*, not *what*. Non-obvious decisions get a short comment. |
| GEN-7 | MUST | Every key `AppConfig` reads is in `env/example.json` and documented in `env/README.md` (what it is, example value, whether release builds require it). Adding, renaming or removing a key updates both files and is mentioned in the MR description. Real env files (`env/dev.json`, `env/prod.json`, …) are git-ignored. |
| GEN-8 | MUST | Config (API base URL, feature flags) is read only through `AppConfig` (`appConfigProvider`). No hardcoded URLs or `String.fromEnvironment` calls elsewhere. |

## 2. Dart (DART)

| ID | Level | Rule |
|---|---|---|
| DART-1 | MUST | No `dynamic` except at JSON boundaries (`fromJson`/`toJson`, `HttpClient`). Use `Object?` and narrow, or a proper type. |
| DART-2 | MUST | No `// ignore:` / `// ignore_for_file:` without a comment on the same line explaining why. |
| DART-3 | SHOULD | Avoid the null assertion operator (`!`) and `as` casts except at well-known boundaries (JSON decoding, generated code). Prefer pattern matching (`if (x case final y?)`, `switch`). |
| DART-4 | MUST | Data classes (DTOs, states, provider and family params, config) are immutable and built with `freezed`. No mutable public fields. Not data classes, so written by hand, with only final fields: exceptions, `ThemeExtension`s (Flutter defines their `copyWith`/`lerp`) and the option items a widget takes (`FilterOption`, `AppNavigationItem`). A data class written by hand anyway says why in a comment (e.g. `AuthTokens`, whose `toString` must hide the tokens). |
| DART-5 | MUST | Closed sets of cases are `sealed` classes or enums and are handled with exhaustive `switch`, not `if`/`else` chains with a fallback (`switch (state) { MutationPending() => … }`). |
| DART-6 | MUST | Generated files (`*.g.dart`, `*.freezed.dart`) are committed, never edited by hand, and regenerated in the same commit as the source change. |
| DART-7 | SHOULD | Prefer `final` locals and `const` constructors/widgets wherever the analyzer allows. |
| DART-8 | MUST | Async code awaits or explicitly ignores every `Future` (`unawaited(...)` with a reason). No fire-and-forget calls that can throw unhandled. |

## 3. Files and structure (FS)

| ID | Level | Rule |
|---|---|---|
| FS-1 | MUST | File and folder names are `snake_case` (`http_client.dart`, `food_card.dart`). Types are `UpperCamelCase`, members `lowerCamelCase`. |
| FS-2 | MUST | Code goes in the right place: |

```
lib/
  main.dart               # calls bootstrap() only
  app/                    # bootstrap, root widget, router, global ProviderScope overrides
  core/                   # infrastructure reused everywhere: config, network, auth, state,
                          # storage, connectivity, error, forms, format, settings, logging
  ui/                     # design system: tokens, theme, generic widgets (no feature knowledge)
  features/<resource>/    # dto.dart, <resource>.dart (domain), <resource>_api.dart,
                          # <resource>_providers.dart, presentation/
  l10n/                   # app_vi.arb (template) + app_en.arb; gen/ is generated (UI-3)
test/                     # mirrors lib/ (lib/core/network/http_client.dart → test/core/network/http_client_test.dart)
env/                      # example.json + README.md (real env files are git-ignored)
assets/fonts/             # bundled Inter (OFL)
```

| ID | Level | Rule |
|---|---|---|
| FS-3 | MUST | A feature doesn't import from another feature's folder. Shared code moves to `core/` or `ui/`. `core/` and `ui/` never import from `features/` or `app/`. |
| FS-4 | SHOULD | A folder with a public API exposes it through a barrel file named after the folder (`core/network/network.dart`); import the barrel, not internal files. |
| FS-5 | SHOULD | One main public declaration per file (one widget, one class, one provider group). Small private helpers may live next to it. |
| FS-6 | MUST | Imports inside `lib/` use `package:smart_market/...`, not relative paths that climb out of the folder (`../../`). |
| FS-7 | SHOULD | Folders in `core/` depend on each other without cycles. Lower layers (`config`, `storage`, `logging`, `network`) never import higher ones (`auth`, `state`); code that wires two folders together lives in the higher one (the authenticated `httpClientProvider` is in `core/auth/`, not `core/network/`). |

## 4. State management (STATE)

State uses Riverpod 3 (`flutter_riverpod`), with providers written by hand (no `riverpod_generator`). The split mirrors `web/`: **server state** (data owned by the backend) lives in query providers and changes through mutations; **client state** (session, active group, theme, locale, connectivity) lives in `Notifier`s.

| ID | Level | Rule |
|---|---|---|
| STATE-1 | MUST | There is exactly one `ProviderScope`, created in `lib/app/bootstrap.dart`. Global overrides (fake APIs, test doubles) go there or in tests, nowhere else. No global mutable singletons outside Riverpod (no `static` state, no service locators). |
| STATE-2 | MUST | Server state is read through query providers in `features/<resource>/<resource>_providers.dart`: `FutureProvider.autoDispose` for a single value, `FutureProvider.autoDispose.family` when it takes arguments. Widgets never call API classes, and never fetch in `initState` + `setState`. |
| STATE-3 | MUST | Every value a query provider uses to fetch is either a family argument or a watched provider (`ref.watch(activeGroupIdProvider)`). Never `ref.read` inside a provider's body. Family arguments are `freezed` params classes or primitives, so equality works. |
| STATE-4 | MUST | Data that belongs to a family group watches `activeGroupIdProvider`, so switching groups refetches it and never shows the previous group's data. |
| STATE-5 | MUST | Writes go through the mutation helper in `core/state/` (`MutationController`), never by calling the API from a widget. The mutation declares what it invalidates next to its definition in `<resource>_providers.dart`; widgets don't call `ref.invalidate` for server data. UI reactions (navigation, toast, closing a sheet, resetting a form) go at the call site. |
| STATE-6 | MUST | An optimistic update must roll back on error and surface the error. The UI never shows unsaved data as if it were saved. Use `updateWhere` / `removeWhere` on the `PaginatedController`: their undo reverts only that change, so concurrent updates and refetched data are kept, including a refresh that was already running when the change was made. When two updates stack on one item and the earlier one fails first, its undo can't separate the changes and refetches the list instead. |
| STATE-7 | MUST | Paged lists use `PaginatedController` and `PaginatedListView` from `core/state/` and `ui/`. Don't reimplement page tracking, `hasMore` or load-more guards in a feature. |
| STATE-8 | MUST | Widgets render `AsyncValue` through `AsyncValueView` (or an exhaustive `switch` when the layout needs it). It keeps data on screen during a refresh but not when an input changed (STATE-4); forms pass `keepDataOnError: true` so a failed background refetch doesn't drop unsaved input. A retry from the error view shows progress until it ends (a hand-written `switch` checks `isLoading` before the error). While the retry policy retries a failed refetch, Riverpod reports it as a reload, so views show the spinner (never data that may belong to the previous input) and forms keep their data. Errors are shown with the message from `ErrorMessageMapper`, never `error.toString()`. |
| STATE-9 | MUST | `ref.watch` in `build`, `ref.read` in callbacks, `ref.listen` for side effects (navigation, toasts). Never `ref.read` in `build`, never `ref.watch` in callbacks. After an `await` in a `Notifier`, check `ref.mounted` before touching state. |
| STATE-10 | SHOULD | Query providers are `autoDispose`. Reference data that rarely changes (categories, units) keeps itself alive with the `cacheFor(duration)` helper instead of dropping `autoDispose`. |
| STATE-11 | SHOULD | Query providers attach a `CancelToken` that cancels on dispose (helper in `core/state/`) and pass it to the API, so leaving a screen cancels its requests. |
| STATE-12 | MUST | Client state is a `Notifier`/`AsyncNotifier` with an immutable state class and named methods (`setThemeMode`, `selectGroup`). No `StateProvider` or `ChangeNotifierProvider` for new code. Persisted client state reads and writes through `core/storage/` and falls back to a default if storage is empty or corrupt. |
| STATE-13 | MUST | Retries are configured once on the `ProviderScope` (no retry for 4xx or auth errors). Don't add retry loops in providers or APIs. |
| STATE-14 | MUST | Logging out or a session expiry clears every user-scoped state. Nothing from the previous user may stay readable. |

The building blocks live in `lib/core/state/` (`state.dart` barrel):

| Need | Use |
|---|---|
| Read one value / one detail | `FutureProvider.autoDispose(.family)` + `ref.cancelToken()` |
| Paged list | `paginatedProvider<T, Filter>(...)` + `PaginatedListView` |
| Write | `mutationProvider<Arg, Result>(...)`, or `mutationFamilyProvider<Key, Arg, Result>(...)` for per-item writes |
| Data of the family group | `ref.watch(activeGroupIdProvider)` |
| Refetch when the app returns / the network is back | `ref.refetchOnResume()` |
| Reference data (categories, units) | `ref.cacheFor(const Duration(minutes: 30))` |
| Data of the signed-in user | `ref.watch(currentUserIdProvider)` |

Example providers, in `features/foods/food_providers.dart`:

```dart
final foodDetailProvider = FutureProvider.autoDispose.family<FoodResponse, String>((ref, id) {
  ref.refetchOnResume();
  return ref.watch(foodApiProvider).getById(id, cancelToken: ref.cancelToken());
});

// A refetch reloads a paged list from page 1, so refetchOnResume is a
// trade-off here: fresh data from other family members vs. losing the
// loaded pages and scroll position after 30 s away. Worth it for this list.
final foodPagesProvider = paginatedProvider<FoodResponse, FoodFilter>((ref, filter) {
  ref.refetchOnResume();
  final api = ref.watch(foodApiProvider);
  final groupId = ref.watch(activeGroupIdProvider);
  return (request, cancelToken) =>
      api.list(groupId, filter, request, cancelToken: cancelToken);
});

final createFoodMutation = mutationProvider<CreateFoodRequest, FoodResponse>(
  (ref, dto) => ref.read(foodApiProvider).create(ref.read(activeGroupIdProvider), dto),
  invalidates: () => [foodPagesProvider],
);

// Optimistic, one state per item so several items can be toggled at once.
// The arg carries the filter of the list on screen: the optimistic update
// must target that list instance, not a default one nobody watches.
final markEatenMutation =
    mutationFamilyProvider<String, ({bool eaten, FoodFilter filter}), FoodResponse>(
  (ref, id, arg) => ref.read(foodApiProvider).markEaten(id, arg.eaten),
  optimistic: (ref, id, arg) => ref
      .read(foodPagesProvider(arg.filter).notifier)
      .updateWhere((f) => f.id == id, (f) => f.copyWith(eaten: arg.eaten)),
  // Not foodPagesProvider: invalidating a paged list reloads it from page 1
  // and loses the scroll position on every toggle. The optimistic update
  // already shows the change; pull-to-refresh and resume resync the list.
  invalidates: (id) => [foodDetailProvider(id)],
);
```

Invalidate a paged list after writes that change which items it contains or their order (create, delete, a change to the field it is sorted by); for an in-place change of one item, update it with `updateWhere` instead.

Usage in widgets:

```dart
// Read
AsyncValueView(
  value: ref.watch(foodDetailProvider(id)),
  onRetry: () => ref.invalidate(foodDetailProvider(id)),
  data: (food) => FoodDetailBody(food: food),
);

// Paged list: pull-to-refresh, infinite scroll, empty/error states included
PaginatedListView(
  provider: foodPagesProvider(filter),
  itemBuilder: (context, food) => FoodCard(food: food),
);

// Write: pending state on the button, UI reaction at the call site
AppButton(
  label: l10n.save,
  isLoading: ref.watch(createFoodMutation).isPending,
  onPressed: () async {
    final result = await ref.read(createFoodMutation.notifier).run(dto);
    if (!context.mounted) return;
    switch (result) {
      case MutationSuccess(): context.pop();
      case MutationFailure(:final error): showAppToast(context, errorMessageOf(error, l10n), isError: true);
      case MutationIdle() || MutationPending(): break;
    }
  },
);
```

## 5. HTTP (HTTP)

| ID | Level | Rule |
|---|---|---|
| HTTP-1 | MUST | Only API classes and `lib/core/network/` use `HttpClient`. No direct `dio`, `http` or other HTTP packages anywhere else, except the auth interceptor in `core/auth/` (SEC-3). `CancelToken` is re-exported by `core/network/network.dart`; import it from there. |
| HTTP-2 | MUST | Each resource has one API: an `abstract interface class FoodApi` in `features/foods/food_api.dart` with an HTTP implementation (`HttpFoodApi`) that receives `HttpClient` through its constructor. A `foodApiProvider` exposes it. Other code depends on the interface through the provider, never `HttpFoodApi(...)` directly. |
| HTTP-3 | MUST | Each API method takes the request DTO as a typed parameter and returns the typed response DTO (`Future<FoodResponse> create(CreateFoodRequest dto)`). `Future<void>` for responses with no body. |
| HTTP-4 | MUST | Query strings are passed as `params`, not built into the path by hand. |
| HTTP-5 | MUST | `HttpClient` throws only `ApiException` subclasses from `core/network/` (`BadRequestException`, `UnauthorizedException`, `ForbiddenException`, `NotFoundException`, `ConflictException`, `ServerException`, `UnexpectedStatusException`, `NetworkException`, `RequestTimeoutException`, `CancelledException`, `InvalidResponseException`). Each carries `statusCode`, `code` and `message` from the backend body. Handle a case with a pattern (`on NotFoundException`) or by `code`, not by comparing raw status numbers. Don't parse error bodies outside `core/network/`. |
| HTTP-6 | MUST | Cross-cutting HTTP behavior (base URL, auth header, token refresh, error mapping, logging) lives in `HttpClient` and its interceptors, not in API classes or callers. |
| HTTP-7 | MUST | DTOs are `freezed` classes with `json_serializable` in `features/<resource>/dto.dart`, named `<Action><Resource>Request` for request bodies, `<Resource>Response` for responses, and `<Resource>Filter` for list query params (paging comes separately as `PageRequest`). Field names match the backend contract exactly. Paged responses use `Paginated<T>` from `core/network/` and take a `PageRequest`. |
| HTTP-8 | MUST | Request DTOs contain only fields the backend accepts: the API validates with `forbidNonWhitelisted`, so an extra field is a 400. Optional fields that are null are omitted (`includeIfNull: false`), not sent as `null`, unless the backend contract says null clears the value. |
| HTTP-9 | SHOULD | API method names describe the action, not the HTTP verb: `list`, `getById`, `create`, `update`, `remove`, then verb-first names for other endpoints (`markPurchased`, `assignItem`). |
| HTTP-10 | MUST | API classes are stateless: the only field is the injected `HttpClient`. No caches, tokens or user data in fields. |
| HTTP-11 | SHOULD | Each API that the backend doesn't serve yet has a `Fake<Resource>Api` (in-memory) in the same folder, selected by `foodApiProvider` when `AppConfig.useFakeApi` is true. It follows the agreed backend contract, including error cases (`NotFoundException`, `ConflictException`). |

Example API:

```dart
// lib/features/foods/food_api.dart
abstract interface class FoodApi {
  Future<Paginated<FoodResponse>> list(String groupId, FoodFilter filter, PageRequest page, {CancelToken? cancelToken});
  Future<FoodResponse> getById(String id, {CancelToken? cancelToken});
  Future<FoodResponse> create(String groupId, CreateFoodRequest dto);
  Future<FoodResponse> update(String id, UpdateFoodRequest dto);
  Future<void> remove(String id);
}

class HttpFoodApi implements FoodApi {
  HttpFoodApi(this._http);

  final HttpClient _http;

  @override
  Future<Paginated<FoodResponse>> list(String groupId, FoodFilter filter, PageRequest page, {CancelToken? cancelToken}) {
    return _http.get(
      '/groups/$groupId/foods',
      params: {...filter.toJson(), ...page.toJson()},
      cancelToken: cancelToken,
      decode: Paginated.decoder(FoodResponse.fromJson),
    );
  }

  // ...
}

final foodApiProvider = Provider<FoodApi>((ref) {
  final config = ref.watch(appConfigProvider);
  return config.useFakeApi ? FakeFoodApi() : HttpFoodApi(ref.watch(httpClientProvider));
});
```

## 6. Auth and security (SEC)

| ID | Level | Rule |
|---|---|---|
| SEC-1 | MUST | Access and refresh tokens are stored only through `TokenStorage` (`flutter_secure_storage`). Never in `shared_preferences`, files, logs, state classes exposed to widgets, or crash reports. |
| SEC-2 | MUST | Never log passwords, tokens, the `Authorization` header, OTP codes or full request bodies of auth endpoints. The HTTP logger redacts them and runs only when `AppConfig.logHttp` is true. |
| SEC-3 | MUST | Only the auth interceptor in `core/auth/` adds the `Authorization` header and refreshes tokens. Refresh is single-flight, and the rotated refresh token from every refresh response replaces the stored one. A request is replayed only with tokens rotated from the token it was sent with, never with another session's tokens (after a logout and a new sign-in). |
| SEC-4 | MUST | Release builds use an `https://` API base URL. Cleartext HTTP is allowed only in debug builds for local development. |
| SEC-5 | MUST | Role and permission checks in the app (`isGroupAdmin`, hiding a button) are for UX only. The backend checks again; never skip a request or trust local state as authorization. |
| SEC-6 | MUST | User identity comes from the session, not from user input or persisted UI state. Don't send a user ID to say whose data to load when the backend can take it from the token. |
| SEC-7 | SHOULD | Deep links and push notification payloads are treated as untrusted: parse them into typed routes and ignore anything unknown. |
| SEC-8 | MUST | Tokens never leave the device: the keychain items use a `*_this_device` accessibility on iOS (`SecureTokenStorage.keychain`) and Android auto backup stays off (`allowBackup="false"`), so a backup restored on another phone doesn't carry the session. |
| SEC-9 | MUST | Signing out never waits on the network for long: the backend revoke call has a short timeout and the local tokens are cleared whatever its outcome. |

## 7. Domain logic (DOMAIN)

The backend owns the business rules and enforces them. The app keeps the logic the UI needs (derived values, display rules, client-side validation, formatting) in one place per resource instead of spreading it across widgets.

| ID | Level | Rule |
|---|---|---|
| DOMAIN-1 | MUST | Each resource's domain logic lives in `features/<resource>/<resource>.dart` as top-level functions or extension methods over the DTO types. Widgets and providers call them instead of writing the logic inline (`expiryStatus(food, today)`, not `food.expiresAt.difference(now).inDays <= 3` in a widget). |
| DOMAIN-2 | MUST | Domain code is pure: same input, same output, no side effects. It doesn't import Flutter, Riverpod, `core/network`, or API classes. The current date/time is a parameter, never `DateTime.now()` inside. |
| DOMAIN-3 | SHOULD | When a DTO's shape is awkward for the UI, add a mapper in the domain file and apply it in the provider. Don't add mappers by default. |
| DOMAIN-4 | SHOULD | Domain logic used by several features goes in `core/` (e.g. `core/format/`), not in one feature imported by another (FS-3). |
| DOMAIN-5 | MUST | Client-side validation (`core/forms/` validators) mirrors the backend DTO rules and runs before any request, offline included. It's for UX only (SEC-5). |

## 8. UI (UI)

| ID | Level | Rule |
|---|---|---|
| UI-1 | MUST | Build screens from the widgets in `lib/ui/`. Don't write a feature-local version of a widget `ui/` provides (button, text field, empty state, error view, confirm dialog, status badge). |
| UI-2 | MUST | Colors, text styles, spacing and radii come from the theme and tokens in `lib/ui/` (`Theme.of(context)`, the app `ThemeExtension`). No hardcoded `Color(0x…)`, `Colors.*`, font sizes or magic paddings in features. New tokens are added for both light and dark themes. |
| UI-3 | MUST | User-facing text comes from the localization files (`l10n`), Vietnamese first. No hardcoded strings in widgets. |
| UI-4 | MUST | Destructive actions (delete, remove member, leave group) ask for confirmation with `ConfirmDialog`. |
| UI-5 | MUST | Status is never shown by color alone: use `StatusBadge` (color + label + icon) for expiry, purchased/not purchased and similar states. |
| UI-6 | MUST | Every screen that loads data handles loading, error (with retry), empty and data states. Lists support pull-to-refresh. |
| UI-7 | SHOULD | Widgets are small `StatelessWidget`/`ConsumerWidget` classes, not private `_buildX()` methods returning widgets. Use `ConsumerWidget` only where a widget watches providers, and keep it as low in the tree as possible. |
| UI-8 | SHOULD | Interactive elements are accessible: tap targets at least 48×48, `Semantics`/`tooltip` on icon-only buttons, labels on text fields. Layouts work on small phones and with large text (no overflow). |
| UI-9 | MUST | Navigation uses `go_router` with the routes defined in `lib/app/router/`, navigating by the path constants in `AppRoutes` (`context.go(AppRoutes.account)`). No `Navigator.push` with inline routes, no path strings typed in screens. Route parameters are parsed and validated in the router, not in the screen. |
| UI-10 | MUST | Numbers (quantities, prices) are formatted with `core/format/` helpers and right-aligned in lists and tables; text is left-aligned. |

## 9. Testing (TEST)

Tests use `flutter_test` and `mocktail` (`flutter test`, `flutter test --coverage`).

| ID | Level | Rule |
|---|---|---|
| TEST-1 | MUST | Test files mirror `lib/` under `test/` and end in `_test.dart` (`lib/core/network/http_client.dart` → `test/core/network/http_client_test.dart`). |
| TEST-2 | MUST | Domain functions (DOMAIN-1) have unit tests covering each rule and its edge cases (e.g. expiry exactly 3 days away, already expired, timezone midnight). |
| TEST-3 | MUST | Code in `lib/core/` has unit tests. A change in behavior updates or adds tests in the same MR. |
| TEST-4 | MUST | A bug fix comes with a test that fails without the fix. |
| TEST-5 | MUST | Providers are tested with a `ProviderContainer` (`ProviderContainer.test()` or one disposed in `tearDown`) and overrides for the API provider (fake or `mocktail` mock), not by mocking `HttpClient` internals. |
| TEST-6 | SHOULD | Widgets with behavior (forms, validation messages, conditional states) have widget tests that find elements by text, semantics label or widget type, not by private keys. |
| TEST-7 | MUST | Tests never call a real backend or real platform plugins. Mock at the boundary: a fake `HttpClientAdapter` for `core/network`, a fake API for providers, in-memory `TokenStorage` and storage for persistence. |

## 10. Git and merge requests (GIT)

| ID | Level | Rule |
|---|---|---|
| GIT-1 | MUST | Commit messages follow Conventional Commits with the `mobile` scope: `feat(mobile): …`, `fix(mobile): …`, `chore(mobile): …`, `refactor(mobile): …`, `test(mobile): …`, `docs(mobile): …`. |
| GIT-2 | SHOULD | One concern per commit. Setup, refactors and features go in separate commits, so the MR can be reviewed commit by commit. |
| GIT-3 | MUST | `pubspec.lock` changes only come with matching `pubspec.yaml` changes. |
| GIT-4 | SHOULD | New dependencies are justified in the MR description (why, and why not something already installed). Prefer packages from verified publishers. |
| GIT-5 | MUST | Changes to native config (`android/`, `ios/`: permissions, manifest, Gradle, Info.plist, signing) are listed in the MR description with the reason. |

---

## Adding a feature

`features/profile/` is the reference slice; copy its shape.

1. `dto.dart`: request/response DTOs from the backend controller and DTO files (HTTP-7, HTTP-8). Run `dart run build_runner build`.
2. `<resource>.dart`: pure display/validation rules over the DTOs, with unit tests (DOMAIN-1, TEST-2).
3. `<resource>_api.dart`: the interface, `Http<Resource>Api`, a `Fake<Resource>Api` when the endpoint isn't live yet, and `<resource>ApiProvider` choosing between them (HTTP-2, HTTP-11).
4. `<resource>_providers.dart`: query providers, paged lists and mutations with their `invalidates` (STATE-2..7). Group data watches `activeGroupIdProvider`.
5. `presentation/`: screens built from `lib/ui/` widgets; strings in `lib/l10n/app_vi.arb` + `app_en.arb` (UI-1, UI-3).
6. Routes in `lib/app/router/` (UI-9). Replace the tab's `ComingSoonScreen` when the feature owns a tab.

---

## Review configuration

Read by the `/review-mr` skill. The skill holds the scoring and verdict rules shared by every service; this section holds what is specific to `mobile/`.

**Checks.** Run from `mobile/`, in this order:

| Check | Command | When |
|---|---|---|
| Install | `flutter pub get` | Always |
| Format | `dart format --output=none --set-exit-if-changed lib test` | Always |
| Generated code | `dart run build_runner build`, then `git status --porcelain -- lib test` must be empty | When `build_runner` is in `pubspec.yaml` |
| Analyze | `flutter analyze` | Always |
| Tests | `flutter test` | Always |
| Coverage | `flutter test --coverage` | Always; report coverage of the changed files from `coverage/lcov.info` |
| Build | `flutter build apk --debug --dart-define-from-file=env/example.json` | Always |
| Outdated | `flutter pub outdated` | When `pubspec.yaml` or `pubspec.lock` changed; report discontinued or retracted packages |

**Dimensions.** The rules each review dimension checks:

| Dimension | Rules |
|---|---|
| Test coverage | TEST-1..7 |
| Architecture | GEN-8, FS-2..7, STATE-1..5, STATE-7, STATE-12, STATE-13, DOMAIN-1..4, HTTP-1, HTTP-2, HTTP-6, HTTP-10, HTTP-11, UI-1, UI-9 |
| Code style | GEN-5, GEN-6, DART-1..8, FS-1, STATE-8, STATE-9, UI-2, UI-3, UI-7, UI-8, UI-10, GIT-1, GIT-2 |
| API style | HTTP-3..5, HTTP-7..9, STATE-6, STATE-10, STATE-11, UI-4..6 |
| Security | GEN-4, SEC-1..9, STATE-14, DOMAIN-5 |
| Migration safety | GEN-3, GEN-7, GIT-3..5 |

GEN-1 and GEN-2 are checked before scoring: a failing check (GEN-2) or a change outside `mobile/` (GEN-1) affects the verdict directly.

**Critical rules.** Breaking these is always 🔴 Critical: GEN-1, GEN-4, SEC-1, SEC-2, SEC-4, STATE-14.
