// InputManager.swift
// Emulates mouse and tablet/stylus inputs.

import CoreGraphics
import Foundation

struct TabletEvent: Decodable {
    let action: String
    let x: Double
    let y: Double
    let pressure: Double
    let toolType: String
}

class InputManager {
    private let displayID: CGDirectDisplayID
    private let source = CGEventSource(stateID: .combinedSessionState)
    
    init(displayID: CGDirectDisplayID) {
        self.displayID = displayID
    }
    
    func handleEvent(data: Data) {
        let decoder = JSONDecoder()
        guard let event = try? decoder.decode(TabletEvent.self, from: data) else {
            print("Failed to decode tablet event JSON")
            return
        }
        
        let bounds = CGDisplayBounds(displayID)
        if bounds.isNull || bounds.isEmpty {
            print("Virtual display bounds are null or empty")
            return
        }
        
        // Map normalized coordinates (0.0 - 1.0) to the virtual display coordinates
        let mappedX = bounds.origin.x + CGFloat(event.x) * bounds.size.width
        let mappedY = bounds.origin.y + CGFloat(event.y) * bounds.size.height
        let targetPoint = CGPoint(x: mappedX, y: mappedY)
        
        var mouseType: CGEventType
        let button: CGMouseButton = .left
        
        switch event.action {
        case "down":
            mouseType = .leftMouseDown
        case "move":
            mouseType = event.toolType == "stylus" && event.pressure > 0 ? .leftMouseDragged : .leftMouseDragged
            // Note: If S Pen is touching, it's a drag event.
            if event.pressure == 0.0 {
                mouseType = .mouseMoved
            }
        case "hover":
            mouseType = .mouseMoved
        case "up":
            mouseType = .leftMouseUp
        default:
            return
        }
        
        // Create mouse event
        guard let cgEvent = CGEvent(
            mouseEventSource: source,
            mouseType: mouseType,
            mouseCursorPosition: targetPoint,
            mouseButton: button
        ) else {
            print("Failed to create CGEvent")
            return
        }
        
        // If it's a stylus event, inject tablet metadata (pressure, subtype)
        if event.toolType == "stylus" {
            // Set subtype to tabletPoint (1)
            cgEvent.setIntegerValueField(.mouseEventSubtype, value: 1)
            // Set pressure (0.0 to 1.0)
            cgEvent.setDoubleValueField(.tabletEventPointPressure, value: event.pressure)
        }
        
        // Post the event to the system
        cgEvent.post(tap: .cghidEventTap)
    }
}
