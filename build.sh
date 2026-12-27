#!/bin/bash
# Builds TapFix.apk. Needs a JDK (17 or newer), zip and the Android SDK (build-tools and a platform).
# Optional: ANDROID_HOME, KEYSTORE (default key.jks), KS_PASS (default "tapfix").
# Without a keystore a new one is made. An APK signed with another key cannot update an
# installed TapFix; uninstall the old one first.
set -euo pipefail
cd "$(dirname "$0")"

SDK=${ANDROID_HOME:-$HOME/Android/Sdk}
TOOLS=$(ls -d "$SDK"/build-tools/* | sort -V | tail -1)
JAR=$(ls -d "$SDK"/platforms/android-*/android.jar | sort -V | tail -1)
KEYSTORE=${KEYSTORE:-key.jks}
KS_PASS=${KS_PASS:-tapfix}
[ -n "${JAVA_HOME:-}" ] && export PATH="$JAVA_HOME/bin:$PATH"

OUT=$(mktemp -d)
trap 'rm -r "$OUT"' EXIT
mkdir "$OUT/stub" "$OUT/cls" "$OUT/dex"

# the stubs only describe the Xposed API to the compiler; they are not packed into the APK
javac --release 17 -d "$OUT/stub" $(find stubs -name '*.java')
javac --release 17 -cp "$OUT/stub" -d "$OUT/cls" $(find src -name '*.java')
"$TOOLS/d8" --release --min-api 30 --lib "$JAR" --classpath "$OUT/stub" --output "$OUT/dex" \
    $(find "$OUT/cls" -name '*.class')
"$TOOLS/aapt2" compile --dir res -o "$OUT/res.zip"
"$TOOLS/aapt2" link -I "$JAR" --manifest AndroidManifest.xml -A assets -o "$OUT/raw.apk" "$OUT/res.zip"
(cd "$OUT/dex" && zip -q ../raw.apk classes.dex)
"$TOOLS/zipalign" -f -p 4 "$OUT/raw.apk" "$OUT/aligned.apk"

[ -f "$KEYSTORE" ] || keytool -genkeypair -keystore "$KEYSTORE" -storepass "$KS_PASS" \
    -keypass "$KS_PASS" -alias k -keyalg RSA -keysize 2048 -validity 9000 -dname CN=TapFix
"$TOOLS/apksigner" sign --ks "$KEYSTORE" --ks-pass "pass:$KS_PASS" --v4-signing-enabled false \
    --out TapFix.apk "$OUT/aligned.apk"
"$TOOLS/apksigner" verify TapFix.apk
echo "built TapFix.apk"
