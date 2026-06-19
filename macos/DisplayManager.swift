// DisplayManager.swift
// Handles virtual display creation and screen capturing using ScreenCaptureKit.

import CoreGraphics
import CoreImage
import Foundation
import ScreenCaptureKit
import AVFoundation

class CaptureOutput: NSObject, SCStreamOutput {
    var onFrame: ((CMSampleBuffer) -> Void)?
    
    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen else { return }
        onFrame?(sampleBuffer)
    }
}

class DisplayManager {
    var display: CGVirtualDisplay?
    var stream: SCStream?
    private var captureOutput: CaptureOutput?
    
    private let ciContext = CIContext(options: [CIContextOption.useSoftwareRenderer: false])
    private let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    
    var onFrameAvailable: ((Data) -> Void)?
    
    init(width: Int = 1920, height: Int = 1200) {
        setupDisplay(width: width, height: height)
    }
    
    func setupDisplay(width: Int, height: Int) {
        let descriptor = CGVirtualDisplayDescriptor()
        descriptor.setDispatchQueue(DispatchQueue.main)
        descriptor.name = "S9FE Tablet Display"
        descriptor.maxPixelsWide = UInt32(width)
        descriptor.maxPixelsHigh = UInt32(height)
        descriptor.sizeInMillimeters = CGSize(width: 250, height: 160)
        descriptor.productID = 0x5e9b
        descriptor.vendorID = 0x04e8 // Samsung Vendor ID
        descriptor.serialNum = 0x0001
        
        let display = CGVirtualDisplay(descriptor: descriptor)
        self.display = display
        print("Virtual display created with ID: \(display.displayID)")
        
        let settings = CGVirtualDisplaySettings()
        settings.hiDPI = 1
        settings.modes = [
            CGVirtualDisplayMode(width: UInt(width), height: UInt(height), refreshRate: 60)
        ]
        display.apply(settings)
    }
    
    func startCapture(width: Int = 1920, height: Int = 1200) {
        guard let display = display else { return }
        
        Task {
            do {
                // 1. Get shareable content
                let availableContent = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
                
                // 2. Find our virtual display
                guard let scDisplay = availableContent.displays.first(where: { $0.displayID == display.displayID }) else {
                    print("Error: Could not find virtual display (ID \(display.displayID)) in ScreenCaptureKit")
                    return
                }
                
                // 3. Create content filter
                let filter = SCContentFilter(display: scDisplay, excludingApplications: [], exceptingWindows: [])
                
                // 4. Configure stream
                let config = SCStreamConfiguration()
                config.width = width
                config.height = height
                config.minimumFrameInterval = CMTime(value: 1, timescale: 60) // Up to 60 FPS
                config.queueDepth = 3
                config.showsCursor = true
                
                // 5. Create stream
                let stream = SCStream(filter: filter, configuration: config, delegate: nil)
                
                // 6. Set up stream output
                let captureOutput = CaptureOutput()
                captureOutput.onFrame = { [weak self] sampleBuffer in
                    self?.processFrame(sampleBuffer)
                }
                
                try stream.addStreamOutput(
                    captureOutput,
                    type: .screen,
                    sampleHandlerQueue: DispatchQueue.global(qos: .userInteractive)
                )
                
                // Keep references to prevent deallocation
                self.stream = stream
                self.captureOutput = captureOutput
                
                // 7. Start capture
                try await stream.startCapture()
                print("ScreenCaptureKit stream started successfully")
                
            } catch {
                print("Failed to start ScreenCaptureKit capture: \(error.localizedDescription)")
            }
        }
    }
    
    private func processFrame(_ sampleBuffer: CMSampleBuffer) {
        guard let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        
        // Wrap the CVPixelBuffer in CIImage
        let ciImage = CIImage(cvImageBuffer: imageBuffer)
        
        // Convert to JPEG
        let options = [CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): 0.6] // 60% quality
        if let jpegData = self.ciContext.jpegRepresentation(
            of: ciImage,
            colorSpace: self.colorSpace,
            options: options
        ) {
            self.onFrameAvailable?(jpegData)
        }
    }
    
    func stopCapture() {
        guard let stream = stream else { return }
        Task {
            do {
                try await stream.stopCapture()
                print("ScreenCaptureKit stream stopped successfully")
            } catch {
                print("Failed to stop ScreenCaptureKit stream: \(error.localizedDescription)")
            }
            self.stream = nil
            self.captureOutput = nil
        }
    }
}
