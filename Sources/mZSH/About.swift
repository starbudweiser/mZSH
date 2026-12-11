// Fenêtre « À propos » (modèle Socle : swift/AboutWindow.swift).
import AppKit

@MainActor
enum About {
    private static var window: NSWindow?

    static func show() {
        window = makeWindow()
        window?.center()
        window?.present()
    }

    private static func label(_ text: String, size: CGFloat = 12, bold: Bool = false, secondary: Bool = false) -> NSTextField {
        let field = NSTextField(wrappingLabelWithString: text)
        field.font = bold ? NSFont.boldSystemFont(ofSize: size) : NSFont.systemFont(ofSize: size)
        field.textColor = secondary ? .secondaryLabelColor : .labelColor
        field.alignment = .center
        field.preferredMaxLayoutWidth = 300
        field.widthAnchor.constraint(lessThanOrEqualToConstant: 300).isActive = true
        return field
    }

    private static func makeWindow() -> NSWindow {
        let info = Bundle.main.infoDictionary ?? [:]
        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.widthAnchor.constraint(equalToConstant: 84).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 84).isActive = true
        let name = label("mZSH", size: 17, bold: true)
        let colored = NSMutableAttributedString(attributedString: name.attributedStringValue)
        colored.addAttribute(.foregroundColor, value: Brand.nsColor, range: NSRange(location: 0, length: 1))
        name.attributedStringValue = colored
        let link = NSButton(title: "♥ " + T("Soutenir le projet"), target: Link.shared, action: #selector(Link.open))
        link.isBordered = false
        link.contentTintColor = .linkColor

        let views: [NSView] = [
            icon, name,
            label("Version \(info["CFBundleShortVersionString"] as? String ?? "?") (\(info["CFBundleVersion"] as? String ?? "?"))", secondary: true),
            label("DESKTOP MAC TOOLKIT", secondary: true),
            label(T("Réglez zsh et iTerm sans toucher à un fichier.")),
            label("Stéphan Le Gac & Claude", bold: true),
            label(T("Comprend Oh My Zsh, SwiftTerm, Powerlevel10k, zsh-autosuggestions (MIT), zsh-syntax-highlighting (BSD) et Atkinson Hyperlegible Next (OFL)."), size: 11, secondary: true),
            link,
        ]
        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 12
        stack.edgeInsets = NSEdgeInsets(top: 28, left: 28, bottom: 24, right: 28)
        stack.widthAnchor.constraint(equalToConstant: 356).isActive = true
        let w = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = T("À propos de mZSH")
        w.isReleasedWhenClosed = false
        w.contentView = stack
        w.setContentSize(stack.fittingSize)
        return w
    }

    private final class Link: NSObject {
        static let shared = Link()
        @objc func open() { NSWorkspace.shared.open(URL(string: "https://github.com/sponsors/starbudweiser")!) }
    }
}
