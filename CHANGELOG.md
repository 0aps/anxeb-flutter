# Changelog

## 3.0.0

Breaking release: migrated to **sound null safety** and **Flutter 3.41 / Dart 3.11**.
The package now requires Dart `>=3.0.0`. All public APIs are null-safe; constructor
parameters that were implicitly optional are now nullable (`?`) and a handful are
`required`.

### Dependency changes (downstream-visible)

- **Replaced discontinued packages** (Dart 3 incompatible):
  - `image_crop` → `image` (image resize/crop now backed by the pure-Dart `image` package)
  - `ai_barcode` → `mobile_scanner` (live barcode scanner helper)
  - `scan` → `mobile_scanner` (barcode-from-image parsing in `Device.scan`)
- **Major version bumps with API changes:**
  - `google_sign_in` 5 → 7 — uses the new authentication/authorization split.
    `signInOption` / `SignInOption` removed from Google auth settings.
  - `flutter_facebook_auth` 4 → 7 — `AccessToken.token` → `tokenString`; classic-token
    metadata (userId/expires/permissions) only on `ClassicToken`.
  - `go_router` 8 → 17, `firebase_*` 2 → 4/12/16, `permission_handler` 10 → 12,
    `sign_in_with_apple` 4 → 8, `camera`, `app_settings` 4 → 7, and others.
  - `qr_flutter` `QrImage` → `QrImageView` (now styled via `eyeStyle`/`dataModuleStyle`).
- **Pinned for compatibility:**
  - `file_picker` pinned to stable `^8.3.7` (12.x is prerelease-only).
  - `package_info_plus` `^9.0.1` (10.x requires `win32 ^6` which conflicts with stable `file_picker`).
  - `dependency_overrides: intl: 0.20.2` — forces the Flutter-SDK-pinned `intl` for
    `flutter_translate`, which only uses `Intl.defaultLocale`/`Intl.plural` (unaffected).
- **Retained but unmaintained:** `bluetooth_print` (caps at Dart `<3.0.0`) still compiles
  and works under Dart 3, but is abandoned — plan to migrate to `bluetooth_print_plus`.

### Known follow-ups (not done in this release)

- `WillPopScope` is still used in 3 places. It is deprecated (not removed) in Flutter 3.41;
  migrate to `PopScope` when convenient (behavior-sensitive change).
- Auth (`google`/`facebook`) and hardware helpers (`camera`/`scanner`/`printer`) were
  migrated against new APIs but require on-device verification.
