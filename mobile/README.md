# Đi chợ thông minh: mobile app

Flutter app for the smart-market project. Coding and review rules are in
[docs/conventions.md](docs/conventions.md); every merge request is reviewed against
them with `/review-mr`.

## Setup

1. Install Flutter stable (3.47 or newer; Dart ≥ 3.13.5) and add `flutter/bin` to `PATH`.
2. For Android builds, install Android Studio (Android SDK + an emulator) and run
   `flutter doctor --android-licenses`.
3. From `mobile/`:

   ```bash
   flutter pub get                      # also generates lib/l10n/gen
   cp env/example.json env/dev.json     # then edit, see env/README.md
   ```

> **Windows, non-ASCII paths:** `build_runner` fails with "package_config.json did not
> contain its own root package" when the checkout path contains characters such as
> `Đa ứng dụng`. Map the repo to a drive letter and run the tools from there:
> `subst S: "C:\path\to\Đa ứng dụng"`, then `cd S:\mobile`.
>
> Gradle (Android builds) breaks on such paths too. Build from the `subst` drive, and add
> `kotlin.incremental=false` to `~/.gradle/gradle.properties`: with the project on `S:` and
> the Gradle cache on `C:`, the Kotlin incremental cache fails with "Could not close
> incremental caches".

> **Behind a proxy:** Gradle ignores the system proxy. Set `systemProp.http.proxyHost`,
> `systemProp.http.proxyPort` and the matching `systemProp.https.*` keys in
> `~/.gradle/gradle.properties`. If the proxy intercepts TLS, also add
> `systemProp.javax.net.ssl.trustStoreType=Windows-ROOT` so the JDK trusts the Windows
> certificate store.

## Run

```bash
# Against the local backend (api/: docker compose up, migrate, seed, npm run start:dev)
flutter run --dart-define-from-file=env/dev.json

# Without a backend: copy env/example.json to env/fake.json and set
# "USE_FAKE_API": "true". Every API with a fake then uses in-memory data.
# Demo account: demo@smartmarket.vn / password123
flutter run --dart-define-from-file=env/fake.json
```

## Checks

The same list `/review-mr` runs (see **Review configuration** in the conventions):

```bash
dart format --output=none --set-exit-if-changed lib test
dart run build_runner build     # generated files must not change
flutter analyze
flutter test --coverage
flutter build apk --debug --dart-define-from-file=env/example.json
```

## Architecture

```
lib/
  app/        bootstrap, root widget, router (session redirect), bottom-nav shell
  core/       config · network · auth · state · storage · connectivity · settings
              error · forms · format · logging
  ui/         design tokens from Figma (AppColors, AppSpacing, AppRadius, Inter) and
              generic widgets
  features/   auth, home, profile (reference slice); one folder per resource
  l10n/       app_vi.arb (template), app_en.arb
```

Data flows `widget → providers → API class → HttpClient`. State management is
Riverpod 3 with hand-written providers:

| Concern | Where |
|---|---|
| Server reads | `FutureProvider.autoDispose(.family)` in `<resource>_providers.dart`, rendered with `AsyncValueView` |
| Paged lists | `paginatedProvider` + `PaginatedListView` (`core/state/paginated_controller.dart`) |
| Writes | `mutationProvider` / `mutationFamilyProvider`: pending state, `invalidates`, optimistic rollback (`core/state/mutation.dart`) |
| Session | `SessionController` (`core/auth/`): restore, login, register, logout, expiry |
| Token refresh | `AuthInterceptor` + `TokenRefresher`: one serialized refresh for concurrent 401s, rotated tokens stored |
| Family group scope | `activeGroupIdProvider` (`core/state/active_group.dart`) |
| Sync | `ref.refetchOnResume()`: refetch after 30 s in background or when the network returns |
| Client state | `ThemeModeController`, `LocaleController`, `isOnlineProvider` |
| Retries | `appRetryPolicy` on the `ProviderScope`: transient errors only |
| Errors | `ApiException` subclasses → `errorMessageOf(...)` → Vietnamese message |

Most backend endpoints the features need don't exist yet; build the screen
against a `Fake<Resource>Api` (see `features/profile/profile_api.dart`) and switch
to the HTTP one when the endpoint lands.

## Backend gaps

Where the live backend (`api/`) doesn't match the contract the app and its
fakes follow yet. Reported to the API team; the app is built for the contract.

| Gap | Effect in the app |
|---|---|
| `LoginDto` doesn't accept the device fields (`deviceFingerprint`, `deviceType`, `deviceName`) and `forbidNonWhitelisted` is on | The app doesn't send them; no per-device sessions |
| Validation errors come back as `HTTP_ERROR` without per-field details | Forms validate locally first; a server-side field error shows as a general message |
| A missing profile answers `500 INTERNAL_SERVER_ERROR` instead of `404 USER_PROFILE_NOT_FOUND`, and no profile row is ever created | Account and Edit profile show an error for every real user |
| No endpoint verifies a `pending` account's email | A new account can't sign in until it is activated in the database |
| Email and username conflicts share the code `CONFLICT` | Sign-up says "email or username already in use" |
| No group, fridge, shopping, meal, recipe, statistics, notification or upload APIs | Those features run on fakes only |
