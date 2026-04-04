import SwiftUI

/// Resizable divider for panel widths
struct ResizableDivider: View {
    @State private var isDragging = false

    var body: some View {
        Rectangle()
            .fill(isDragging ? Color.accentColor : Color(nsColor: .separatorColor))
            .frame(width: 1)
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { _ in
                        isDragging = true
                    }
                    .onEnded { _ in
                        isDragging = false
                    }
            )
            .onHover { hovering in
                if hovering {
                    NSCursor.resizeLeftRight.push()
                } else {
                    NSCursor.pop()
                }
            }
    }
}

#if os(macOS)
import AppKit

// Custom cursor for resize
extension NSCursor {
    static func pushResizeLeftRight() {
        let image = NSImage(size: NSSize(width: 8, height: 16))
        image.lockFocus()
        NSColor.separatorColor.set()
        let path = NSBezierPath(rect: NSRect(x: 3, y: 0, width: 2, height: 16))
        path.fill()
        image.unlockFocus()
        NSCursor(image: image, hotSpot: NSPoint(x: 4, y: 8)).push()
    }
}
#endif
