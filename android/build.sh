#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
bt="$ANDROID_HOME/build-tools/35.0.0"
jar="$ANDROID_HOME/platforms/android-35/android.jar"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
mkdir "$out/assets" "$out/classes"
node android/assets.mjs "$out/assets"
"$bt/aapt2" compile --dir android/res -o "$out/res.zip"
"$bt/aapt2" link -I "$jar" -A "$out/assets" --manifest android/AndroidManifest.xml -o "$out/app.apk" "$out/res.zip"
javac --release 8 -cp "$jar" -d "$out/classes" android/Main.java
"$bt/d8" --min-api 26 --lib "$jar" --output "$out" "$out"/classes/app/granny/*.class
(cd "$out" && zip -q app.apk classes.dex)
"$bt/zipalign" -f 4 "$out/app.apk" "$out/aligned.apk"
: "${SIGN_DIR:=$HOME/.hey-granny}"
umask 077
mkdir -p "$SIGN_DIR"
if [ ! -f "$SIGN_DIR/beta.p12" ]; then
 openssl rand -hex 32 > "$SIGN_DIR/pass"
 keytool -genkeypair -alias granny -keystore "$SIGN_DIR/beta.p12" -storepass:file "$SIGN_DIR/pass" -keyalg RSA -keysize 3072 -validity 10000 -dname "CN=Hey Granny Beta"
fi
"$bt/apksigner" sign --ks "$SIGN_DIR/beta.p12" --ks-pass "file:$SIGN_DIR/pass" --out Hey-Granny.apk "$out/aligned.apk"
"$bt/apksigner" verify --verbose Hey-Granny.apk
