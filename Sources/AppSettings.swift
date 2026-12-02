import Foundation

/// Small wrapper around `UserDefaults` that stores the app preferences.
final class AppSettings {

    static let shared = AppSettings()

    private enum Keys {
        static let skipAds = "ytl.skipAds"
        static let backgroundPlayback = "ytl.backgroundPlayback"
        static let desktopMode = "ytl.desktopMode"
    }

    private let defaults = UserDefaults.standard

    /// Hide ad slots and try to skip in-stream ads (best effort JavaScript).
    var skipAds: Bool {
        get { defaults.bool(forKey: Keys.skipAds) }
        set { defaults.set(newValue, forKey: Keys.skipAds) }
    }

    /// Keep playback alive when the app is sent to the background. Defaults to `true`.
    var backgroundPlayback: Bool {
        get {
            if defaults.object(forKey: Keys.backgroundPlayback) == nil {
                return true
            }
            return defaults.bool(forKey: Keys.backgroundPlayback)
        }
        set { defaults.set(newValue, forKey: Keys.backgroundPlayback) }
    }

    /// Request the desktop version of youtube.com instead of m.youtube.com.
    var desktopMode: Bool {
        get { defaults.bool(forKey: Keys.desktopMode) }
        set { defaults.set(newValue, forKey: Keys.desktopMode) }
    }
}
