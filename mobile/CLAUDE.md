@docs/conventions.md

## Working in `mobile/`

- Flutter app for "Đi chợ tiện lợi" (smart-market). State management: Riverpod 3, providers written by hand. Data classes: `freezed` + `json_serializable`.
- Run every command from `mobile/`. The full check list is in **Review configuration** in `docs/conventions.md`; run it before declaring a change done.
- The backend contract lives in `../api` (NestJS). Read the controller and DTOs there before writing a DTO or an API class; don't guess field names.
- After changing a `freezed`/`json_serializable` class, run `dart run build_runner build` (from the `subst` drive on Windows, see README) and commit the generated files with the change (DART-6).
