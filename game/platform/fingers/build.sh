#!/usr/bin/env bash
# Disposable emulator instrumentation, built outside the source directory.
set -euo pipefail
src="$(cd "$(dirname "$0")" && pwd)"
platform="$ANDROID_HOME/platforms/android-36/android.jar"
key="$2"
cd "$1"
mkdir classes dex
"$JAVA_HOME/bin/javac" -source 8 -target 8 -classpath "$platform" -d classes "$src/Drive.java"
d8 --min-api 26 --lib "$platform" --output dex classes/uk/ajlabs/fieldschecks/Drive.class
aapt package -f -M "$src/AndroidManifest.xml" -I "$platform" -F test-unsigned.apk
(cd dex && aapt add ../test-unsigned.apk classes.dex)
zipalign -f 4 test-unsigned.apk aligned.apk
apksigner sign --ks "$key" --ks-key-alias androiddebugkey --ks-pass pass:android --out fingers.apk aligned.apk
apksigner verify fingers.apk
