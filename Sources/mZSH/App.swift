import AppKit
import SwiftUI
import mZSHCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    static let base = NSSize(width: 1160, height: 800)
    let model = AppModel()
    var window: NSWindow!

    private var args: [String] { CommandLine.arguments }
    private var captureDir: URL? {
        args.firstIndex(of: "--capture").flatMap { $0 + 1 < args.count ? URL(fileURLWithPath: args[$0 + 1]) : nil }
    }

    func applicationDidFinishLaunching(_ note: Notification) {
        ITerm.postScriptName = { NSFont(name: $0, size: 12)?.fontName ?? $0 }
        Fonts.register()
        Socle.brand("mZSH", color: Brand.color)
        model.applyAppearance()
        let zoom = InterfaceZoom.fitting(model.zoom, in: NSScreen.main?.visibleFrame.size ?? Self.base, base: Self.base)
        WindowChrome.scale = zoom
        window = ZoomableWindow(contentRect: NSRect(x: 0, y: 0, width: Self.base.width * zoom, height: Self.base.height * zoom),
                                styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.title = "mZSH"
        window.isReleasedWhenClosed = false
        window.delegate = self
        WindowChrome.apply(window)
        window.contentView = NSHostingView(rootView: Shell(model: model))
        window.setContentSize(NSSize(width: Self.base.width * zoom, height: Self.base.height * zoom))
        window.contentMinSize = NSSize(width: Self.base.width * zoom, height: Self.base.height * zoom)
        window.center()
        model.window = window
        buildMenu()
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self, let step = InterfaceZoom.shortcut(e) else { return e }
            self.zoom(step)
            return nil
        }
        model.load()

        // Essais, sur un faux dossier personnel seulement : --install, --page <nom>.
        if model.paths.sandbox {
            if args.contains("--install") && !model.installed { model.install(moveSecrets: false) }
            if let i = args.firstIndex(of: "--page"), i + 1 < args.count, let p = Page(rawValue: args[i + 1]) { model.page = p; model.sheet = nil }
        }
        if let dir = captureDir { capture(to: dir); return }
        if args.contains("--silent") { window.orderBack(nil) } else { window.makeKeyAndOrderFront(nil); NSApp.activate() }
        DispatchQueue.main.async { WindowChrome.placeButtons(self.window) }
        if !model.paths.sandbox {
            let engine = UpdateEngine.shared
            engine.configure(repo: "mZSH", lang: { L.lang }, brandName: "mZSH")
            engine.autoCheck = { UserDefaults.standard.object(forKey: "updCheck") as? Bool ?? true }
            engine.autoInstall = { UserDefaults.standard.bool(forKey: "updAuto") }
            engine.canInstall = { [weak self] in self?.model.busy == nil }
            engine.start()
            engine.installAppMenuItem()
        }
    }

    /// Essais : chaque page rendue hors écran, sans passer au premier plan.
    private func capture(to dir: URL) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        window.setFrameOrigin(NSPoint(x: -4000, y: -4000))
        window.orderBack(nil)
        WindowChrome.placeButtons(window)
        var shots: [(String, () -> Void)] = Page.allCases.map { p in (p.rawValue, { self.model.page = p; self.model.sheet = nil }) }
        shots.insert(("premier", { self.model.page = .themes; self.model.openInstall() }), at: 0)
        shots.append(("sable", { self.model.page = .themes; self.model.sheet = nil; self.model.appearance = "light" }))
        func next(_ i: Int) {
            guard i < shots.count else { self.model.appearance = "dark"; NSApp.terminate(nil); return }
            shots[i].1()
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                let view = self.window.contentView!.superview!
                if let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                    view.cacheDisplay(in: view.bounds, to: rep)
                    try? rep.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent("\(shots[i].0).png"))
                }
                next(i + 1)
            }
        }
        next(0)
    }

    // MARK: Menus

    private func buildMenu() {
        let main = NSMenu()
        func sub(_ title: String) -> NSMenu {
            let item = NSMenuItem(), menu = NSMenu(title: title)
            item.submenu = menu
            main.addItem(item)
            return menu
        }
        func add(_ menu: NSMenu, _ title: String, _ action: Selector, _ key: String, target: AnyObject? = nil) {
            let i = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
            i.target = target
        }
        let appMenu = sub("mZSH")
        add(appMenu, T("À propos de mZSH"), #selector(about), "", target: self)
        appMenu.addItem(.separator())
        add(appMenu, T("Réglages…"), #selector(settings), ",", target: self)
        appMenu.addItem(.separator())
        add(appMenu, T("Masquer mZSH"), #selector(NSApplication.hide(_:)), "h")
        add(appMenu, T("Quitter mZSH"), #selector(NSApplication.terminate(_:)), "q")
        let edit = sub(T("Édition"))
        add(edit, T("Annuler"), Selector(("undo:")), "z")
        add(edit, T("Couper"), #selector(NSText.cut(_:)), "x")
        add(edit, T("Copier"), #selector(NSText.copy(_:)), "c")
        add(edit, T("Coller"), #selector(NSText.paste(_:)), "v")
        add(edit, T("Tout sélectionner"), #selector(NSText.selectAll(_:)), "a")
        InterfaceZoom.addMenuItems(to: sub(T("Présentation")), titles: (T("Agrandir"), T("Réduire l'interface"), T("Taille réelle")),
                                   target: self, actions: (#selector(zoomIn), #selector(zoomOut), #selector(zoomReset)))
        let win = sub(T("Fenêtre"))
        add(win, T("Placer dans le Dock"), #selector(NSWindow.performMiniaturize(_:)), "m")
        add(win, T("Fermer"), #selector(NSWindow.performClose(_:)), "w")
        NSApp.mainMenu = main
    }

    @objc private func about() { About.show() }
    @objc private func settings() { model.page = .settings; window.makeKeyAndOrderFront(nil) }
    @objc private func zoomIn() { zoom(1) }
    @objc private func zoomOut() { zoom(-1) }
    @objc private func zoomReset() { zoom(0) }

    private func zoom(_ step: Int) {
        let allowed = InterfaceZoom.available(in: window.screen?.visibleFrame.size ?? Self.base, base: Self.base)
        setZoom(InterfaceZoom.next(from: model.zoom, step: step, in: allowed))
    }

    func setZoom(_ z: Double) {
        model.zoom = z
        InterfaceZoom.resize(window, to: z, base: Self.base)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationWillTerminate(_ note: Notification) { model.cleanUp() }
    func windowDidResize(_ n: Notification) { WindowChrome.placeButtons(window) }
    func windowDidBecomeKey(_ n: Notification) { WindowChrome.placeButtons(window) }
    func windowDidResignKey(_ n: Notification) { WindowChrome.placeButtons(window) }
    func windowDidExitFullScreen(_ n: Notification) { WindowChrome.placeButtons(window) }
}

enum Brand {
    static let color = Socle.dynamic(dark: (0.50, 0.82, 0.78, 1), light: (0.06, 0.42, 0.38, 1))
    static let nsColor = NSColor(name: nil) { a in
        a.bestMatch(from: [.darkAqua, .aqua]) == .aqua ? NSColor(srgbRed: 0.06, green: 0.42, blue: 0.38, alpha: 1)
                                                      : NSColor(srgbRed: 0.50, green: 0.82, blue: 0.78, alpha: 1)
    }
}
