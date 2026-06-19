#!/bin/bash
# package.sh
# Automates compiling the app, packaging it into a .app bundle, and creating a .dmg installer.

set -e

echo "Cleaning old build files..."
rm -rf ScreenMirror.app ScreenMirror.dmg dmg_root ../ScreenMirror.dmg

echo "Compiling ScreenMirror Swift GUI app..."
swiftc -import-objc-header Bridge.h main.swift AppDelegate.swift ViewController.swift DisplayManager.swift InputManager.swift WSServer.swift -o ScreenMirror -framework Cocoa -framework CoreGraphics -framework Foundation -framework Network -framework CoreImage -framework ScreenCaptureKit -framework AVFoundation

echo "Creating ScreenMirror.app bundle..."
mkdir -p ScreenMirror.app/Contents/MacOS
mkdir -p ScreenMirror.app/Contents/Resources

# Move the compiled binary into the bundle
mv ScreenMirror ScreenMirror.app/Contents/MacOS/

# Copy Info.plist
cp Info.plist ScreenMirror.app/Contents/

# Create PkgInfo file (standard for macOS apps)
echo -n "APPL????" > ScreenMirror.app/Contents/PkgInfo

echo "Packaging ScreenMirror.dmg installer..."
mkdir -p dmg_root
cp -R ScreenMirror.app dmg_root/

# Create a symlink to /Applications for easy drag-and-drop install
ln -s /Applications dmg_root/Applications

# Build the disk image
hdiutil create -volname "ScreenMirror" -srcfolder dmg_root -ov -format UDZO ../ScreenMirror.dmg

echo "Cleaning up temporary packaging folder..."
rm -rf dmg_root

echo "--------------------------------------------------------"
echo "SUCCESS! Packaged DMG is available at: ../ScreenMirror.dmg"
echo "--------------------------------------------------------"
