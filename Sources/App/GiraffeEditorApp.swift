import AppKit
import SwiftUI

@main
struct GiraffeEditorApp: App {
  init() {
    NSApplication.shared.appearance = NSAppearance(named: .aqua)
  }

  var body: some Scene {
    WindowGroup {
      RootView()
    }
    .commands {
      EditorCommands()
    }
  }
}
