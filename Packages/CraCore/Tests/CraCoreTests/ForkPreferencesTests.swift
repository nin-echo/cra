import CraCore
import Testing

/// A fork under its owner's bundle identifier takes Cra's preferences over once; upstream's own builds take none.
struct ForkPreferencesTests {
    @Test func aForkTakesOverCrasPreferences() {
        #expect(ForkPreferences.inherited(by: "co.example.cra") == "dk.kildahl.cra")
        #expect(ForkPreferences.inherited(by: "dk.kildahl.cra") == nil)
        // Upstream's dev and test builds keep their own on purpose.
        #expect(ForkPreferences.inherited(by: "dk.kildahl.cra.dev") == nil)
        #expect(ForkPreferences.inherited(by: "dk.kildahl.cra.engine") == nil)
        #expect(ForkPreferences.inherited(by: nil) == nil)
    }

    @Test func aPreferenceTheForkAlreadyHasStays() {
        let old: [String: Any] = ["appIcon": "neon", "updateChannel": "stable"]
        let new: [String: Any] = ["updateChannel": "new"]
        let missing = ForkPreferences.missing(from: old, in: new)
        #expect(missing.count == 1 && missing["appIcon"] as? String == "neon")
    }
}
