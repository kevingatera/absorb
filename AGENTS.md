# AGENTS.md

Homelab fork of the Absorb Flutter app. Work on `homelab`. Upstream updates, signed builds and releases follow the `sync-absorb-upstream` skill, which is kept outside this repository. Without it, don't release or install on a phone.

## Changing code

- Keep the homelab UI and data behavior when you bring upstream fixes across, one concern at a time instead of broad conflict-heavy merges.
- `build/` and `release-artifacts/` are generated. Keep a file there only if it is a release you were asked to keep.
- Don't copy Audiobookshelf-specific auth assumptions into other apps without adapting them.

## Building

- Use the Flutter version in `.flutter-version`.
- The homelab app builds for arm64 only:

      flutter build apk --debug --flavor homelab --target-platform android-arm64

- Debug and release builds both read `android/key.properties`. On a machine without the release key, point it at a throwaway key. Do that only there, and never overwrite a `key.properties` that names the release key. Such a build can't update an installed homelab app, so don't uninstall the app to get it on.
- Signed builds, phone installs and phone measurements run on the machine that holds the release key. Never copy the key, `key.properties` or their passwords to another computer.

## Before installing on a phone

- Read the installed build number. The new build needs a higher one, raised by the smallest step (`--build-number`), because Android won't go back to a lower one later:

      adb shell dumpsys package com.barnabas.absorb.homelab | grep versionCode

- The number alone doesn't show which build is there, so also run the installed-app check in `sync-absorb-upstream`. Another branch may have been installed since.

## Validation

- Run `flutter analyze` and the tests for what you changed. Most analyzer findings under `packages/` come from vendored code, but some packages carry homelab patches.
- `test/utils/contrast_test.dart` fails on Windows because its allowlist uses forward slashes in paths.
- Run `scripts/check-homelab-apk` on a homelab release APK before you ship it.
