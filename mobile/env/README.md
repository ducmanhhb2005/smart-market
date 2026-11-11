# Environment files

The app reads its configuration at build time from a JSON file passed with
`--dart-define-from-file`. `AppConfig` (`lib/core/config/app_config.dart`) is the only
code that reads these keys (GEN-8).

```bash
cp env/example.json env/dev.json   # then edit env/dev.json
flutter run --dart-define-from-file=env/dev.json
```

Only `example.json` and this README are committed. Every other file in this folder (`dev.json`, `prod.env`...) is git-ignored (GEN-7).

| Key | Meaning | Example | Required in release |
|---|---|---|---|
| `API_BASE_URL` | Backend base URL including the `/api/v1` prefix. Android emulator reaches the host machine at `10.0.2.2`; iOS simulator at `localhost`; a real device needs the machine's LAN IP. Release and profile builds must use `https://` (SEC-4). | `http://10.0.2.2:3000/api/v1` | Yes |
| `USE_FAKE_API` | `true` replaces every API that has a fake (`Fake<Resource>Api`) with its in-memory version, so screens can be built before the backend endpoint exists. | `false` | No (must be `false`) |
| `LOG_HTTP` | `true` logs one line per HTTP request in debug builds: method, path, status and duration. Headers, query values and bodies are never logged (SEC-2). Ignored in profile and release builds. | `true` | No |
