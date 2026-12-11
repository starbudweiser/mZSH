// mZSH : panneau de réglage du Terminal. Démarrage AppKit, interface SwiftUI.
import AppKit
import mZSHCore

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.regular)
    withExtendedLifetime(delegate) { app.run() }
}
