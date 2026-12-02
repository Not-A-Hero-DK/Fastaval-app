#!/usr/bin/env bash
set -euo pipefail
umask 077

: "${PLAY_PACKAGE_NAME:?Set the PLAY_PACKAGE_NAME repository variable}"
: "${ANDROID_UPLOAD_KEYSTORE_B64:?Configure the Android upload keystore}"
: "${ANDROID_UPLOAD_STORE_PASSWORD:?Configure the Android keystore password}"
: "${ANDROID_UPLOAD_KEY_ALIAS:?Configure the Android upload key alias}"
: "${ANDROID_UPLOAD_KEY_PASSWORD:?Configure the Android upload key password}"

if [[ "$PLAY_PACKAGE_NAME" != dk.alea.fastaval.fastaval_app ]]; then
  echo "PLAY_PACKAGE_NAME must match Fastaval's Android application ID." >&2
  exit 1
fi

signing_dir=$(mktemp -d "$RUNNER_TEMP/android-signing.XXXXXX")
trap 'rm -rf "$signing_dir"' EXIT
export ANDROID_UPLOAD_KEYSTORE="$signing_dir/upload-key"
printf '%s' "$ANDROID_UPLOAD_KEYSTORE_B64" | base64 --decode > "$ANDROID_UPLOAD_KEYSTORE"
unset ANDROID_UPLOAD_KEYSTORE_B64

flutter build appbundle --release --no-pub --no-tree-shake-icons \
  --build-name="$RELEASE_VERSION" --build-number="$RELEASE_BUILD"
if ! jarsigner -J-Duser.language=en -verify build/app/outputs/bundle/release/app-release.aab |
  grep -Fx 'jar verified.' >/dev/null; then
  echo "The exported Android App Bundle could not be verified as signed." >&2
  exit 1
fi
