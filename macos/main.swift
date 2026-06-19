// main.swift
// Entry point for the macOS Screen Mirror GUI application.

import AppKit

print("Starting Screen Mirror GUI...")

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate

// Run the application event loop
app.run()
