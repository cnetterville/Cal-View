//
//  MenuBarIconView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI
import AppKit
import Combine

@MainActor
class MenuBarIconProvider: ObservableObject {
    @Published var icon: NSImage
    private var timer: Timer?
    private var lastUpdateDay: Int?
    
    init() {
        let calendar = Calendar.current
        self.lastUpdateDay = calendar.component(.day, from: Date())
        self.icon = Self.createCalendarIcon()
        startTimer()
    }
    
    private func startTimer() {
        // Check every minute if we've crossed into a new day
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.updateIcon()
            }
        }
    }
    
    private func updateIcon() {
        let calendar = Calendar.current
        let now = Date()
        let currentDay = calendar.component(.day, from: now)
        
        // Check if we've crossed into a new day
        if currentDay != lastUpdateDay {
            lastUpdateDay = currentDay
            icon = Self.createCalendarIcon()
        }
    }
    
    // Public method to force refresh the icon
    func refreshIcon() {
        let calendar = Calendar.current
        lastUpdateDay = calendar.component(.day, from: Date())
        icon = Self.createCalendarIcon()
    }
    
    @MainActor
    static func createCalendarIcon() -> NSImage {
        let size = NSSize(width: 22, height: 22)
        let image = NSImage(size: size)
        
        image.lockFocus()
        
        let context = NSGraphicsContext.current?.cgContext
        context?.saveGState()
        
        // Get current day
        let calendar = Calendar.current
        let day = calendar.component(.day, from: Date())
        let dayString = "\(day)"
        
        // Draw red background with rounded corners
        let rect = NSRect(origin: .zero, size: size)
        let cornerRadius: CGFloat = 4
        let path = NSBezierPath(roundedRect: rect.insetBy(dx: 1, dy: 1), xRadius: cornerRadius, yRadius: cornerRadius)
        
        // Gradient background
        let gradient = NSGradient(colors: [
            NSColor(red: 0.95, green: 0.26, blue: 0.21, alpha: 1.0), // #F24336 - Bright red
            NSColor(red: 0.85, green: 0.16, blue: 0.11, alpha: 1.0)  // Darker red
        ])
        gradient?.draw(in: path, angle: 90)
        
        // Draw white header bar at top (for the "tear-off" effect)
        let headerRect = NSRect(x: 1, y: size.height - 5, width: size.width - 2, height: 4)
        let headerPath = NSBezierPath()
        headerPath.move(to: NSPoint(x: headerRect.minX, y: headerRect.minY))
        headerPath.line(to: NSPoint(x: headerRect.minX, y: headerRect.maxY - cornerRadius))
        headerPath.curve(to: NSPoint(x: headerRect.minX + cornerRadius, y: headerRect.maxY),
                        controlPoint1: NSPoint(x: headerRect.minX, y: headerRect.maxY),
                        controlPoint2: NSPoint(x: headerRect.minX, y: headerRect.maxY))
        headerPath.line(to: NSPoint(x: headerRect.maxX - cornerRadius, y: headerRect.maxY))
        headerPath.curve(to: NSPoint(x: headerRect.maxX, y: headerRect.maxY - cornerRadius),
                        controlPoint1: NSPoint(x: headerRect.maxX, y: headerRect.maxY),
                        controlPoint2: NSPoint(x: headerRect.maxX, y: headerRect.maxY))
        headerPath.line(to: NSPoint(x: headerRect.maxX, y: headerRect.minY))
        headerPath.close()
        
        NSColor.white.setFill()
        headerPath.fill()
        
        // Draw binding rings (metal ring style with holes)
        let ringY = size.height - 2.8
        let outerRadius: CGFloat = 1.5
        let innerRadius: CGFloat = 0.7
        
        for x in stride(from: 5.5, through: size.width - 5.5, by: 5.5) {
            // Outer ring (metallic appearance)
            let outerRingRect = NSRect(x: x - outerRadius, y: ringY - outerRadius, 
                                      width: outerRadius * 2, height: outerRadius * 2)
            let outerRingPath = NSBezierPath(ovalIn: outerRingRect)
            
            // Gray metallic ring
            NSColor(white: 0.5, alpha: 1.0).setFill()
            outerRingPath.fill()
            
            // Inner hole (darker to show depth)
            let innerRingRect = NSRect(x: x - innerRadius, y: ringY - innerRadius, 
                                      width: innerRadius * 2, height: innerRadius * 2)
            let innerRingPath = NSBezierPath(ovalIn: innerRingRect)
            NSColor(white: 0.2, alpha: 1.0).setFill()
            innerRingPath.fill()
            
            // Highlight on top-left for metallic shine
            let highlightRect = NSRect(x: x - outerRadius + 0.3, y: ringY + 0.2, 
                                       width: 0.8, height: 0.8)
            let highlightPath = NSBezierPath(ovalIn: highlightRect)
            NSColor(white: 0.75, alpha: 0.8).setFill()
            highlightPath.fill()
        }
        
        // Draw day number
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        
        let fontSize: CGFloat = dayString.count > 1 ? 11 : 13
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: fontSize, weight: .bold),
            .foregroundColor: NSColor.white,
            .paragraphStyle: paragraphStyle
        ]
        
        let textSize = dayString.size(withAttributes: attributes)
        let textRect = NSRect(
            x: (size.width - textSize.width) / 2,
            y: (size.height - textSize.height) / 2 - 1.5,
            width: textSize.width,
            height: textSize.height
        )
        
        dayString.draw(in: textRect, withAttributes: attributes)
        
        // Draw subtle shadow for depth
        context?.restoreGState()
        
        image.unlockFocus()
        
        // Make it template for dark mode support (optional)
        // image.isTemplate = true
        
        return image
    }
    
    deinit {
        timer?.invalidate()
    }
}

// SwiftUI wrapper for the icon
struct MenuBarCalendarIcon: View {
    var body: some View {
        Image(nsImage: MenuBarIconProvider.createCalendarIcon())
            .resizable()
            .frame(width: 22, height: 22)
    }
}
