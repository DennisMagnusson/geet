import SwiftUI

/// Main entry point for the GitVision application
/// Note: App initialization is handled in main.swift with AppDelegate
struct GitVisionApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            MainWindowView()
        }
    }
}
