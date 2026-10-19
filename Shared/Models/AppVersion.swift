import Foundation

/// "1.5.0 (7)" from the bundle — Version (marketing) and Build number.
nonisolated enum AppVersion {
    static var marketing: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?" }
    static var build: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?" }
    static var display: String { "\(marketing) (\(build))" }
}
