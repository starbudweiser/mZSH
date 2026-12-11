import XCTest
@testable import mZSHCore

/// À la demande (MZSH_P10K=1) : un vrai Powerlevel10k installé prend nos réglages. Lecture seule.
final class P10kReal: XCTestCase {
    func testOverrideReachesRealPrompt() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["MZSH_P10K"] != nil)
        let paths = Paths(home: URL(fileURLWithPath: NSHomeDirectory()))
        let base = FileManager.default.temporaryDirectory.appendingPathComponent("mzsh-p10k-\(UUID().uuidString)")
        var c = Config()
        c.theme = "powerlevel10k"
        let plain = try ShellPreview.sample(c, paths: paths, dir: base.appendingPathComponent("a"))
        c.p10k.managed = true
        c.p10k.left = ["dir", "vcs"]
        c.p10k.right = []
        c.p10k.separator = .round
        let custom = try ShellPreview.sample(c, paths: paths, dir: base.appendingPathComponent("b"))
        print("AVANT", plain.debugDescription)
        print("APRES", custom.debugDescription)
        XCTAssertTrue(custom.contains("\u{e0b4}"), "séparateur rond absent")
        XCTAssertFalse(custom.contains("stephan"), "le segment user devait disparaître")
        XCTAssertNotEqual(plain, custom)
    }
}
