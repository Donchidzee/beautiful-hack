import Foundation
import Testing
@testable import Rules

/// A measurement, not a pass/fail gate: 60 street ads, sites and posts written on 1 Dec 2026 without looking at
/// the engine (RulesTests/Blind/blind1.jsonl: 22 illegal, 10 risky, 20 with no sale, 8 that must not be accused).
/// Rules only, without the on-device model's context. Run: swift test --filter blindMeasure
/// First run on 1 Dec 2026 (main @ 16a8e7b): 33/60, illegal caught 8/22, false accusations 4 (7 counting «Illegal Seller»).
@Test func blindMeasure() throws {
    let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("RulesTests/Blind/blind1.jsonl")
    let lines = try String(contentsOf: url, encoding: .utf8).split(separator: "\n")
    var pass = 0, strictFA = 0, lenientFA = 0, caught = 0, accuse = 0
    var out: [String] = []
    for l in lines {
        let o = try JSONSerialization.jsonObject(with: Data(l.utf8)) as! [String: Any]
        let expect = o["expect"] as! String, text = (o["url"] as? String ?? "") + "\n" + (o["text"] as! String)
        let k = RulesEngine.shared.check(text).kind
        let accused = k == .illegalSale || k == .impersonation
        let labelledIllegal = accused || k == .unlistedSeller || k == .anonymousSeller   // UI title «Illegal Seller»
        let ok: Bool
        switch expect {
        case "accuse": ok = accused; accuse += 1; if accused { caught += 1 }
        case "flag": ok = k != .nothingFound && k != .authorisedSeller
        case "none": ok = k == .nothingFound || k == .authorisedSeller
        default: ok = !accused
        }
        if ok { pass += 1 } else { out.append("MISS \(o["id"]!) want \(expect) got \(k)") }
        if ["none", "notaccuse"].contains(expect) { if accused { strictFA += 1 }; if labelledIllegal { lenientFA += 1 } }
    }
    print("BLIND \(pass)/\(lines.count) · illegal caught \(caught)/\(accuse) · false accusations \(strictFA) (with «Illegal Seller» titles: \(lenientFA))")
    out.prefix(40).forEach { print($0) }
}
