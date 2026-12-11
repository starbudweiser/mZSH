// Composants de la maquette (Socle standard) et réglages de lisibilité.
import AppKit
import CoreText
import SwiftUI

enum Fonts {
    static func register() {
        if let url = Bundle.main.url(forResource: "AtkinsonHyperlegibleNext", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

private struct TextStyleModifier: ViewModifier {
    let size: CGFloat
    let weight: Font.Weight
    let mono: Bool
    @AppStorage("readable") private var readable = false
    @AppStorage("textScale") private var scale = 1.0
    func body(content: Content) -> some View {
        let s = size * scale
        content.font(mono ? .system(size: s, weight: weight, design: .monospaced)
                     : readable ? .custom("Atkinson Hyperlegible Next", fixedSize: s).weight(weight)
                     : .system(size: s, weight: weight))
    }
}

extension View {
    func tx(_ size: CGFloat = 13, _ weight: Font.Weight = .regular, mono: Bool = false) -> some View {
        modifier(TextStyleModifier(size: size, weight: weight, mono: mono))
    }
}

struct Muted: View {
    let text: String
    var size: CGFloat = 12
    init(_ text: String, size: CGFloat = 12) { self.text = text; self.size = size }
    var body: some View { Text(branded: text).tx(size).foregroundStyle(Socle.C.textMuted) }
}

struct Btn: View {
    let title: String
    var primary = false
    let action: () -> Void
    init(_ title: String, primary: Bool = false, action: @escaping () -> Void) {
        self.title = title; self.primary = primary; self.action = action
    }
    var body: some View {
        Button(action: action) { Text(title).lineLimit(1) }.buttonStyle(SocleButtonStyle(primary ? .primary : .secondary, height: 30)).fixedSize()
    }
}

private struct CardStretch: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// Les cartes d'une même ligne prennent la même hauteur.
    var cardStretch: Bool { get { self[CardStretch.self] } set { self[CardStretch.self] = newValue } }
}

/// Colonnes de même hauteur : celle de la plus haute.
struct Columns: Layout {
    var ratios: [CGFloat] = [1, 1]
    var spacing: CGFloat = 12

    private func widths(_ total: CGFloat, _ count: Int) -> [CGFloat] {
        let r = (0..<count).map { $0 < ratios.count ? ratios[$0] : 1 }
        let usable = total - spacing * CGFloat(max(0, count - 1))
        return r.map { usable * $0 / r.reduce(0, +) }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let total = proposal.width ?? 900
        let natural = zip(subviews, widths(total, subviews.count)).map { $0.sizeThatFits(ProposedViewSize(width: $1, height: nil)).height }.max() ?? 0
        return CGSize(width: total, height: natural)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        for (view, w) in zip(subviews, widths(bounds.width, subviews.count)) {
            view.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(width: w, height: bounds.height))
            x += w + spacing
        }
    }
}

struct Card<Content: View>: View {
    let title: String
    var note = ""
    /// Longue liste : elle remplit la place et défile.
    var scroll = false
    /// Étirée à la hauteur de la ligne (non pour la première d'une colonne de deux).
    var stretch = true
    @ViewBuilder let content: () -> Content
    @Environment(\.cardStretch) private var inColumns

    private var stack: some View { VStack(alignment: .leading, spacing: 0) { content() } }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).tx(14, .bold).foregroundStyle(Socle.C.textStrong)
                Spacer()
                Muted(note)
            }
            if scroll {
                ScrollView { LazyVStack(alignment: .leading, spacing: 0) { content() }.padding(.trailing, 6) }
            } else {
                stack
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: inColumns && stretch ? .infinity : nil, alignment: .topLeading)
        .background(Socle.C.surface)
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Socle.C.border))
    }
}

/// Pictogramme cliquable, assez grand pour être visé.
struct IconButton: View {
    let symbol: String
    let label: String
    var color = Socle.C.textMuted
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 15)).foregroundStyle(color).frame(width: 28, height: 28).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel(label).help(label)
    }
}

/// Poignée de déplacement d'une ligne.
struct Grip: View {
    var body: some View {
        Image(systemName: "line.3.horizontal").font(.system(size: 15)).foregroundStyle(Socle.C.textMuted)
            .frame(width: 24, height: 28).contentShape(Rectangle()).accessibilityHidden(true)
    }
}

struct Row<Control: View>: View {
    let label: String
    var help = ""
    var mono = false
    var selected = false
    /// Le réglage passe sous son libellé quand il est trop large pour la même ligne.
    var stacked = false
    @ViewBuilder let control: () -> Control
    var body: some View {
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 10))
        layout {
            VStack(alignment: .leading, spacing: 1) {
                Text(branded: label).tx(mono ? 12 : 13, mono: mono).foregroundStyle(Socle.C.textStrong)
                if !help.isEmpty { Muted(help).lineLimit(2) }
            }
            if !stacked { Spacer(minLength: 8) }
            control()
        }
        .padding(.horizontal, 4).padding(.vertical, 5)
        .frame(minHeight: 38)
        .background(selected ? Socle.C.surfaceSelected : .clear)
        .overlay(alignment: .bottom) { Rectangle().fill(Socle.C.border).frame(height: 1) }
    }
}

struct Switch: View {
    @Binding var on: Bool
    let label: String
    var body: some View {
        Button { on.toggle() } label: {
            Capsule().fill(on ? Socle.C.accentFill : Socle.C.control)
                .overlay(Capsule().stroke(Socle.C.border))
                .overlay(alignment: on ? .trailing : .leading) {
                    Circle().fill(Color(red: 0.95, green: 0.92, blue: 0.85)).frame(width: 16, height: 16).padding(2)
                }
                .frame(width: 34, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityValue(on ? "1" : "0")
        .accessibilityAddTraits(.isToggle)
    }
}

struct Segmented<V: Hashable>: View {
    @Binding var value: V
    let options: [(V, String)]
    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.0) { v, label in
                Button { value = v } label: {
                    Text(label).tx(12).lineLimit(1).padding(.horizontal, 10).frame(minHeight: 24)
                        .background(value == v ? Socle.C.accentFill : .clear, in: RoundedRectangle(cornerRadius: 4))
                        .foregroundStyle(value == v ? Socle.C.onAccentFill : Socle.C.textMuted)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(Socle.C.bgSunken, in: RoundedRectangle(cornerRadius: 4))
        .fixedSize()
    }
}

struct Field: View {
    let prompt: String
    @Binding var text: String
    var mono = false
    var body: some View {
        TextField(prompt, text: $text)
            .textFieldStyle(.plain).autocorrectionDisabled()
            .tx(mono ? 12 : 13, mono: mono)
            .padding(.horizontal, 12).frame(minHeight: 32)
            .background(Socle.C.bgSunken)
            .foregroundStyle(Socle.C.textStrong)
    }
}

/// Binding vers « présent dans la liste ».
func membership(_ list: Binding<[String]>, _ value: String) -> Binding<Bool> {
    Binding(get: { list.wrappedValue.contains(value) },
            set: { on in if on { list.wrappedValue.append(value) } else { list.wrappedValue.removeAll { $0 == value } } })
}
