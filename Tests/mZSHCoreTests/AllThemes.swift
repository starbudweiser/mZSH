import XCTest
@testable import mZSHCore

/// Contrôle à la demande (MZSH_ALL_THEMES=1) : chaque thème du catalogue installé produit une vignette. Lecture seule.
final class AllThemes: XCTestCase {
    func testEveryThemeHasASample() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["MZSH_ALL_THEMES"] != nil)
        let paths = Paths(home: URL(fileURLWithPath: NSHomeDirectory()))
        let base = FileManager.default.temporaryDirectory.appendingPathComponent("mzsh-themes-\(UUID().uuidString)")
        let names = Catalog(paths: paths).themes().filter(\.installed).map(\.name)
        var empty: [String] = [], times: [(Double, String)] = []
        let lock = NSLock()
        DispatchQueue.concurrentPerform(iterations: names.count) { i in
            var c = Config()
            c.theme = names[i]
            let start = Date()
            var lines: [[Run]] = []
            var why = ""
            do { lines = ShellPreview.runs(try ShellPreview.sample(c, paths: paths, dir: base.appendingPathComponent("\(i)")), ansi: c.look.scheme.ansi) }
            catch { why = String(error.localizedDescription.prefix(120)) }
            lock.lock(); defer { lock.unlock() }
            times.append((Date().timeIntervalSince(start), names[i]))
            if lines.isEmpty { empty.append("\(names[i]) \(why)") }
        }
        print("TOTAL", names.count, "VIDES", empty.count)
        empty.sorted().forEach { print("VIDE", $0) }
        print("LENTS", times.sorted { $0.0 > $1.0 }.prefix(5))
    }
}
