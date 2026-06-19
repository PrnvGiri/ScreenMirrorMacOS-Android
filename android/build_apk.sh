#!/bin/bash
# build_apk.sh
# Compiles the Android client application and places the installable APK in the project root.

set -e

# Use Android Studio's bundled JDK if available
if [ -d "/Applications/Android Studio.app/Contents/jbr/Contents/Home" ]; then
    export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
    echo "Using Android Studio's bundled JDK: $JAVA_HOME"
fi

echo "Ensuring Gradle wrapper is executable..."
chmod +x gradlew

echo "Compiling Android application in Debug mode..."
./gradlew assembleDebug

APK_PATH="app/build/outputs/apk/debug/app-debug.apk"

if [ -f "$APK_PATH" ]; then
    echo "Copying compiled APK to the root of the project..."
    cp "$APK_PATH" ../ScreenMirrorClient.apk
    echo "--------------------------------------------------------"
    echo "SUCCESS! Android APK is available at: ../ScreenMirrorClient.apk"
    echo "--------------------------------------------------------"
else
    echo "ERROR: Compiled APK not found at $APK_PATH"
    exit 1
fi
