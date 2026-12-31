#!/usr/bin/env bash
# Generates example/ios and example/android and applies the README's setup steps.
set -euo pipefail
cd "$(dirname "$0")/../example"

flutter create --platforms=ios,android --org io.replixa.example --project-name replixa_flutter_example .
rm -rf test

perl -pi -e 's/(id\("org\.jetbrains\.kotlin\.android"\) version )"[^"]+"( apply false)/$1"2.5.0"$2\n    id("org.jetbrains.kotlin.plugin.compose") version "2.5.0" apply false/' \
  android/settings.gradle.kts
perl -pi -e 's/^(\s*)compileSdk = flutter\.compileSdkVersion/$1compileSdk {\n$1    version = release(37) {\n$1        minorApiLevel = 2\n$1    }\n$1}/' \
  android/app/build.gradle.kts
perl -pi -e 's/IPHONEOS_DEPLOYMENT_TARGET = [0-9.]+;/IPHONEOS_DEPLOYMENT_TARGET = 16.0;/' \
  ios/Runner.xcodeproj/project.pbxproj

grep -q 'kotlin.plugin.compose' android/settings.gradle.kts || { echo "Kotlin line not found in android/settings.gradle.kts" >&2; exit 1; }
grep -q 'minorApiLevel' android/app/build.gradle.kts || { echo "compileSdk line not found in android/app/build.gradle.kts" >&2; exit 1; }

flutter pub get
echo
echo "Run: cd example && flutter run --dart-define=REPLIXA_WEBSITE_ID=wk_..."
