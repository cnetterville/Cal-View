//
//  MenuBarIconView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI
import AppKit

/// Draws the red calendar-page icon for the menu bar with a short text on it
/// (the count of today's remaining events, or the day of the month).
enum MenuBarIcon {
    /// Text for the "events left" badge, capped so it always fits the tile.
    static func countText(_ count: Int) -> String {
        count > 9 ? "9+" : "\(max(count, 0))"
    }

    static func image(text: String) -> NSImage {
        let size = NSSize(width: 22, height: 22)

        // A drawing handler (instead of lockFocus) is re-run for whatever
        // scale the menu bar needs, so the icon stays sharp on every display.
        let image = NSImage(size: size, flipped: false) { _ in
            let cornerRadius: CGFloat = 4
            let rect = NSRect(origin: .zero, size: size)

            // Red page
            let page = NSBezierPath(roundedRect: rect.insetBy(dx: 1, dy: 1), xRadius: cornerRadius, yRadius: cornerRadius)
            let gradient = NSGradient(colors: [
                NSColor(red: 0.95, green: 0.26, blue: 0.21, alpha: 1.0),
                NSColor(red: 0.85, green: 0.16, blue: 0.11, alpha: 1.0)
            ])
            gradient?.draw(in: page, angle: 90)

            // White strip across the top, clipped to the page's rounded corners
            NSGraphicsContext.saveGraphicsState()
            page.addClip()
            NSColor.white.setFill()
            NSRect(x: 1, y: size.height - 5, width: size.width - 2, height: 4).fill()
            NSGraphicsContext.restoreGraphicsState()

            // Binding rings
            let ringY = size.height - 2.8
            for x in stride(from: 5.5, through: size.width - 5.5, by: 5.5) {
                NSColor(white: 0.5, alpha: 1.0).setFill()
                NSBezierPath(ovalIn: NSRect(x: x - 1.5, y: ringY - 1.5, width: 3, height: 3)).fill()
                NSColor(white: 0.2, alpha: 1.0).setFill()
                NSBezierPath(ovalIn: NSRect(x: x - 0.7, y: ringY - 0.7, width: 1.4, height: 1.4)).fill()
            }

            // The number
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: text.count > 1 ? 11 : 13, weight: .bold),
                .foregroundColor: NSColor.white,
                .paragraphStyle: paragraph
            ]
            let textSize = text.size(withAttributes: attributes)
            text.draw(
                in: NSRect(
                    x: (size.width - textSize.width) / 2,
                    y: (size.height - textSize.height) / 2 - 1.5,
                    width: textSize.width,
                    height: textSize.height
                ),
                withAttributes: attributes
            )
            return true
        }
        image.isTemplate = false
        return image
    }
}

/// SwiftUI version of the icon, for the Settings preview.
struct MenuBarIconPreview: View {
    let text: String

    var body: some View {
        Image(nsImage: MenuBarIcon.image(text: text))
            .frame(width: 22, height: 22)
    }
}
