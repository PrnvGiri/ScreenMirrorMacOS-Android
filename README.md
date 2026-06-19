# ScreenMirror: Android Tablet as macOS Second Screen

This app turns your Android tablet (specifically optimized for Samsung S9 FE+ with S Pen) into a second monitor for your MacBook, with full support for S Pen drawing pressure and pen hovering.

We have compiled and packaged the app for you so that you can install it without any manual coding or compilation!

---

## 📦 Download / Installation Files

All the packaged installation files are located in the root of this project:
1. **macOS Server**: [ScreenMirror.dmg](./ScreenMirror.dmg) (Double-click to install on your Mac)
2. **Android Client**: [ScreenMirrorClient.apk](./ScreenMirrorClient.apk) (Copy to your tablet to install)

---

## 🚀 Quick Start Guide

### Step 1: Install the macOS Server
1. Double-click the [ScreenMirror.dmg](./ScreenMirror.dmg) file.
2. Drag **ScreenMirror** into your **Applications** folder.
3. Open **ScreenMirror** from your Applications or Launchpad.
4. Click **Start Mirror Server**.
5. When prompted, grant **Screen Recording** permissions in **System Settings → Privacy & Security**.

---

### Step 2: Connect via USB (Recommended for Low Latency)
Using a USB cable ensures zero network lag and a butter-smooth drawing experience.
1. Connect your Android tablet to your MacBook using a USB-C cable.
2. Ensure **USB Debugging** is enabled in your Android tablet's Developer Options.
3. Open a Terminal on your MacBook and run this port-forwarding command:
   ```bash
   adb reverse tcp:8080 tcp:8080
   ```

---

### Step 3: Install & Open the Android App
1. Copy [ScreenMirrorClient.apk](./ScreenMirrorClient.apk) to your Android tablet.
2. Open the file on your tablet to install the app.
3. Launch the app, type `localhost` in the IP address field, and tap **Connect**.
4. The tablet will automatically enter fullscreen mode and show your MacBook's second screen!

*Note: If you want to connect over Wi-Fi instead of USB, make sure both devices are on the same Wi-Fi network, and enter your Mac's local IP address (e.g. `192.168.1.50`) in the tablet app instead of `localhost`.*

---

## 🎨 How to Draw with Stylus (S Pen) Pressure
Once connected:
1. Open **System Settings → Displays** on your Mac. You will see a new display named **S9FE Tablet Display** (1920x1200 resolution, matching the 16:10 aspect ratio of your tablet).
2. Arrange the displays as you like.
3. Open any pressure-sensitive drawing app on your Mac (such as Photoshop, Illustrator, Krita, Clip Studio Paint, or Sketchbook).
4. Drag the drawing app's window over to your tablet screen.
5. Draw using your S Pen! You will see full pen hover support (cursor tracking) and pressure-sensitive brush strokes.

---

## 🛠️ Troubleshooting

### 1. Stylus events are not moving the cursor / clicking
macOS requires **Accessibility** permission to allow the server to simulate clicks, drags, and stylus pressure.
- Open **System Settings → Privacy & Security → Accessibility**.
- Ensure that **ScreenMirror** is enabled in the list.

### 2. Can't run `adb reverse` command
If you don't have ADB installed on your Mac, you can install it using Homebrew:
```bash
brew install android-platform-tools
```
