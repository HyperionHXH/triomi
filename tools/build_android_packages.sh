#!/usr/bin/env bash
set -euo pipefail

flutter=${FLUTTER:-flutter}
outputs=build/app/outputs/flutter-apk
release=build/android-release
mkdir -p "$release"

"$flutter" build apk --release "$@"
cp "$outputs/app-release.apk" "$release/triomi-android.apk"

# Keep the same versionCode across GitHub downloads so users can switch
# packaging at the next update without triggering an Android downgrade.
"$flutter" build apk --release --split-per-abi \
  --android-project-arg=force-version-code-ignoring-abi=true "$@"
for abi in arm64-v8a armeabi-v7a x86_64; do
  cp "$outputs/app-$abi-release.apk" "$release/triomi-android-$abi.apk"
done
