import SwiftUI

/// Main entry point for the Geet application
/// Note: App initialization is handled in main.swift with AppDelegate
struct GeetApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            MainWindowView()
        }
    }
}
