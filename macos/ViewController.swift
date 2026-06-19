// ViewController.swift
// Implements the user interface and binds UI actions to display/server controllers.

import Cocoa

class ViewController: NSViewController {
    
    private var displayManager: DisplayManager?
    private var server: WSServer?
    private var inputManager: InputManager?
    
    private var isServerRunning = false
    
    // UI Elements
    private let statusDot = NSView()
    private let statusLabel = NSTextField(labelWithString: "Server Offline")
    private let toggleButton = NSButton()
    private let instructionLabel = NSTextField(wrappingLabelWithString: "")
    
    override func loadView() {
        // Create the main container view
        let containerView = NSView(frame: NSRect(x: 0, y: 0, width: 480, height: 380))
        containerView.wantsLayer = true
        containerView.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        view = containerView
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    private func setupUI() {
        // Vertical layout container
        let mainStack = NSStackView()
        mainStack.orientation = .vertical
        mainStack.spacing = 20
        mainStack.edgeInsets = NSEdgeInsets(top: 25, left: 30, bottom: 25, right: 30)
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(mainStack)
        
        NSLayoutConstraint.activate([
            mainStack.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mainStack.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            mainStack.topAnchor.constraint(equalTo: view.topAnchor),
            mainStack.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        
        // 1. App Title
        let titleLabel = NSTextField(labelWithString: "ScreenMirror Server")
        titleLabel.font = NSFont.boldSystemFont(ofSize: 22)
        titleLabel.textColor = NSColor.labelColor
        mainStack.addView(titleLabel, in: .top)
        
        // 2. Status Row (Dot + Text)
        let statusStack = NSStackView()
        statusStack.orientation = .horizontal
        statusStack.spacing = 10
        
        statusDot.translatesAutoresizingMaskIntoConstraints = false
        statusDot.widthAnchor.constraint(equalToConstant: 12).isActive = true
        statusDot.heightAnchor.constraint(equalToConstant: 12).isActive = true
        statusDot.wantsLayer = true
        statusDot.layer?.cornerRadius = 6
        statusDot.layer?.backgroundColor = NSColor.systemRed.cgColor // Red initially
        
        statusLabel.font = NSFont.systemFont(ofSize: 14, weight: .medium)
        statusLabel.textColor = NSColor.secondaryLabelColor
        
        statusStack.addView(statusDot, in: .leading)
        statusStack.addView(statusLabel, in: .trailing)
        mainStack.addView(statusStack, in: .top)
        
        // 3. Start/Stop Button
        toggleButton.title = "Start Mirror Server"
        toggleButton.bezelStyle = .push
        toggleButton.font = NSFont.systemFont(ofSize: 14, weight: .bold)
        toggleButton.target = self
        toggleButton.action = #selector(toggleServer)
        toggleButton.translatesAutoresizingMaskIntoConstraints = false
        toggleButton.heightAnchor.constraint(equalToConstant: 40).isActive = true
        mainStack.addView(toggleButton, in: .top)
        
        // Separator
        let separator = NSBox()
        separator.boxType = .separator
        mainStack.addView(separator, in: .top)
        
        // 4. Instructions Card
        let instructionTitle = NSTextField(labelWithString: "Connection Instructions:")
        instructionTitle.font = NSFont.systemFont(ofSize: 12, weight: .bold)
        instructionTitle.textColor = NSColor.secondaryLabelColor
        mainStack.addView(instructionTitle, in: .top)
        
        let infoText = """
        For Lowest Latency (USB Connection):
        1. Connect your Android tablet to your Mac via USB.
        2. Run this command in your Mac's Terminal:
            adb reverse tcp:8080 tcp:8080
        3. Open the Android app, type 'localhost' and tap Connect.
        
        For Wireless Connection (Wi-Fi):
        - Make sure both devices are on the same Wi-Fi.
        - Open the Android app, enter your Mac's IP, and tap Connect.
        """
        
        instructionLabel.stringValue = infoText
        instructionLabel.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        instructionLabel.textColor = NSColor.labelColor
        instructionLabel.drawsBackground = true
        instructionLabel.backgroundColor = NSColor.controlBackgroundColor
        instructionLabel.isEditable = false
        instructionLabel.isSelectable = true
        
        mainStack.addView(instructionLabel, in: .top)
    }
    
    @objc private func toggleServer() {
        if isServerRunning {
            stopServer()
        } else {
            startServer()
        }
    }
    
    private func startServer() {
        print("Starting services...")
        
        // 1. Initialize Display
        let screenWidth = 1920
        let screenHeight = 1200
        let displayManager = DisplayManager(width: screenWidth, height: screenHeight)
        
        guard let display = displayManager.display else {
            let alert = NSAlert()
            alert.messageText = "Failed to create virtual display"
            alert.informativeText = "Check your Screen Recording permissions in System Settings."
            alert.alertStyle = .critical
            alert.runModal()
            return
        }
        
        self.displayManager = displayManager
        
        // 2. Initialize Input & Server
        let inputManager = InputManager(displayID: display.displayID)
        let server = WSServer(port: 8080)
        
        // Bind callbacks
        displayManager.onFrameAvailable = { jpegData in
            server.broadcast(binaryData: jpegData)
        }
        
        server.onMessageReceived = { eventData in
            inputManager.handleEvent(data: eventData)
        }
        
        server.onClientConnected = { [weak self] in
            DispatchQueue.main.async {
                self?.statusDot.layer?.backgroundColor = NSColor.systemGreen.cgColor
                self?.statusLabel.stringValue = "Tablet Connected!"
                displayManager.startCapture(width: screenWidth, height: screenHeight)
            }
        }
        
        server.onClientDisconnected = { [weak self] in
            DispatchQueue.main.async {
                self?.statusDot.layer?.backgroundColor = NSColor.systemOrange.cgColor
                self?.statusLabel.stringValue = "Server Online, Waiting for Tablet..."
                displayManager.stopCapture()
            }
        }
        
        self.inputManager = inputManager
        self.server = server
        
        // Start server
        server.start()
        
        isServerRunning = true
        statusDot.layer?.backgroundColor = NSColor.systemOrange.cgColor // Waiting color
        statusLabel.stringValue = "Server Online, Waiting for Tablet..."
        toggleButton.title = "Stop Mirror Server"
        
        print("Server started on port 8080")
    }
    
    private func stopServer() {
        print("Stopping services...")
        
        displayManager?.stopCapture()
        server?.stop()
        
        displayManager = nil
        server = nil
        inputManager = nil
        
        isServerRunning = false
        statusDot.layer?.backgroundColor = NSColor.systemRed.cgColor
        statusLabel.stringValue = "Server Offline"
        toggleButton.title = "Start Mirror Server"
        
        print("Server stopped")
    }
    
    override func viewWillDisappear() {
        super.viewWillDisappear()
        stopServer()
    }
}
