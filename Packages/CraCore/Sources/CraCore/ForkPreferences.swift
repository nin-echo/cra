import Foundation

/// A fork signed with its owner's Developer ID is built under a bundle identifier of the owner's
/// (`CRA_BUNDLE_ID`, scripts/build.sh): Apple gives an iCloud container and a provisioning profile to an App ID in
/// one's own team, and `dk.kildahl.cra` is upstream's. macOS keeps preferences by bundle identifier, so the first
/// launch under the new one would start with none: the app icon, the update channel, the window's place. They are
/// taken over from Cra's once. The data folder is "Cra" under any identifier and needs nothing.
public enum ForkPreferences {
    public static let upstream = "dk.kildahl.cra"

    /// The preferences a copy with this bundle identifier takes over at its first launch; nil for upstream's own
    /// builds, and for its dev and test builds (`dk.kildahl.cra.dev`, `.engine`), whose preferences are kept apart
    /// on purpose.
    public static func inherited(by bundleID: String?) -> String? {
        guard let bundleID, bundleID != upstream, !bundleID.hasPrefix(upstream + ".") else { return nil }
        return upstream
    }

    /// The mark, in the copy's own preferences, that it was done.
    public static let doneKey = "preferencesTakenOverFrom"

    /// What to write: every preference of the old domain the new one doesn't have yet. One it has stays.
    public static func missing(from old: [String: Any], in new: [String: Any]) -> [String: Any] {
        old.filter { new[$0.key] == nil }
    }
}
