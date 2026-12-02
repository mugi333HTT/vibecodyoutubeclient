import AVFoundation
import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        configureAudioSession()
        return true
    }

    /// Selects the playback audio session category so the volume is not muted by
    /// the silent switch and audio can continue in the background (together with
    /// the `audio` background mode and the JavaScript visibility guard). The
    /// session itself is activated by WebKit when playback starts, so this does
    /// not interrupt other apps' audio at launch.
    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .moviePlayback, options: [])
        } catch {
            // Foreground playback still works if the category cannot be set.
        }
    }
}
