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

    // Count of today's events that haven't ended yet, shown as the number on
    // the icon instead of the day-of-month. Kept in sync with a
    // CalendarViewModel via observeEvents(from:), and recomputed every minute
    // since an event ending changes this count without any calendar-database
    // change to notify about.
    private var remainingEventsToday: Int = 0
    private weak var observedViewModel: CalendarViewModel?
    private var eventsCancellable: AnyCancellable?

    init() {
        let calendar = Calendar.current
        self.lastUpdateDay = calendar.component(.day, from: Date())
        self.icon = Self.createCalendarIcon(remainingEventsToday: 0)
        startTimer()
    }

    private func startTimer() {
        // Recompute every minute — this keeps the remaining-events count
        // accurate as events end throughout the day, and also catches
        // midnight rollover.
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.updateIcon()
            }
        }
    }

    private func updateIcon() {
        let calendar = Calendar.current
        lastUpdateDay = calendar.component(.day, from: Date())
        refreshRemainingEvents()
    }

    /// Starts watching `viewModel`'s events so the icon's number reflects how
    /// many of today's events haven't ended yet — a signal visible without
    /// opening the popover.
    func observeEvents(from viewModel: CalendarViewModel) {
        observedViewModel = viewModel
        eventsCancellable = viewModel.$events
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.refreshRemainingEvents()
            }
        refreshRemainingEvents()
    }

    private func refreshRemainingEvents() {
        let now = Date()
        remainingEventsToday = observedViewModel?.remainingEventsCount(on: now, from: now) ?? 0
        icon = Self.createCalendarIcon(remainingEventsToday: remainingEventsToday)
    }

    // Public method to force refresh the icon
    func refreshIcon() {
        let calendar = Calendar.current
        lastUpdateDay = calendar.component(.day, from: Date())
        refreshRemainingEvents()
    }

    @MainActor
    static func createCalendarIcon(remainingEventsToday: Int = 0) -> NSImage {
        let size = NSSize(width: 22, height: 22)
        let image = NSImage(size: size)
        
        image.lockFocus()
        
        let context = NSGraphicsContext.current?.cgContext
        context?.saveGState()
        
        // Number of today's events that haven't ended yet, shown instead of
        // the date. Capped at a single "9+" so it always fits the tile.
        let countString = remainingEventsToday > 9 ? "9+" : "\(remainingEventsToday)"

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
        
        // Draw the remaining-events count
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center

        let fontSize: CGFloat = countString.count > 1 ? 11 : 13
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: fontSize, weight: .bold),
            .foregroundColor: NSColor.white,
            .paragraphStyle: paragraphStyle
        ]

        let textSize = countString.size(withAttributes: attributes)
        let textRect = NSRect(
            x: (size.width - textSize.width) / 2,
            y: (size.height - textSize.height) / 2 - 1.5,
            width: textSize.width,
            height: textSize.height
        )

        countString.draw(in: textRect, withAttributes: attributes)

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
