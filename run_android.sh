#!/usr/bin/env bash
# Fix stuck Gradle + run on connected Android device (USB)
set -euo pipefail

echo "Stopping any stuck Gradle processes..."
pkill -f "GradleWrapperMain|gradlew" 2>/dev/null || true
sleep 1

echo "Removing broken/partial Gradle downloads..."
rm -rf "$HOME/.gradle/wrapper/dists/gradle-8.7-all" 2>/dev/null || true
find "$HOME/.gradle/wrapper/dists" -name "*.part" -delete 2>/dev/null || true
find "$HOME/.gradle/wrapper/dists" -name "*.lck" -delete 2>/dev/null || true

cd "$(dirname "$0")"

echo "Checking device..."
adb devices -l

echo "Getting dependencies..."
flutter pub get

echo "Building and installing (first build may take 5-15 min)..."
flutter run -d "$(adb devices | awk 'NR>1 && $2=="device"{print $1; exit}')"
