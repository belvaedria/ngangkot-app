#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ ! -s android/key.properties ]]; then
  echo 'Lengkapi android/key.properties sesuai android/key.properties.example untuk rilis.' >&2
  exit 1
fi

flutter pub get
flutter build apk --release --no-pub
source_apk=build/app/outputs/flutter-apk/app-release.apk
target_apk=build/releases/ngangkot.apk
test -s "$source_apk"
mkdir -p build/releases
cp "$source_apk" "$target_apk"
echo "APK untuk diunggah ke storage/app/private/releases/"
ls -lh "$target_apk"
if command -v sha256sum >/dev/null; then
  sha256sum "$target_apk"
fi
