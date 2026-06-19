// AppDelegate.swift
// Manages the application lifecycle and windows.

import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Configure main window
        let styleMask: NSWindow.StyleMask = [.titled, .closable, .miniaturizable]
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 380),
            styleMask: styleMask,
            backing: .buffered,
            defer: false
        )
        
        let viewController = ViewController()
        window.contentViewController = viewController
        window.title = "ScreenMirror Server"
        window.center()
        window.makeKeyAndOrderFront(nil)
        window.isMovableByWindowBackground = true
        
        // Set up standard macOS app menu (so Command-Q works)
        let mainMenu = NSMenu()
        let mainMenuItem = NSMenuItem()
        let subMenu = NSMenu(title: "ScreenMirror")
        let quitMenuItem = NSMenuItem(
            title: "Quit ScreenMirror",
            action: #selector(NSApp.terminate),
            keyEquivalent: "q"
        )
        subMenu.addItem(quitMenuItem)
        mainMenuItem.submenu = subMenu
        mainMenu.items = [mainMenuItem]
        NSApp.mainMenu = mainMenu
        
        // Bring the window to focus
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}
