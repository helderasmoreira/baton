import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct BatonApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = RidesModel()

    var body: some Scene {
        Window("Baton", id: "rides") {
            RidesView()
                .environment(model)
                .frame(minWidth: 480, minHeight: 360)
        }
        .defaultSize(width: 560, height: 620)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Refresh") { model.reload() }
                    .keyboardShortcut("r")
            }
        }

        Settings {
            SettingsView()
        }
    }
}
