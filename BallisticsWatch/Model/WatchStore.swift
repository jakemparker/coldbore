import Foundation
import Observation
import WatchConnectivity

/// Profiles received from the iPhone, cached on the watch so they work offline.
@Observable
final class WatchStore: NSObject, WCSessionDelegate {
    private(set) var payload: WatchPayload?
    var selectedProfileID: UUID? {
        didSet { UserDefaults.standard.set(selectedProfileID?.uuidString, forKey: Self.selectedKey) }
    }

    private static let payloadKey = "watchPayload"
    private static let selectedKey = "watchSelectedProfile"

    override init() {
        super.init()
        if let data = UserDefaults.standard.data(forKey: Self.payloadKey) {
            payload = try? JSONDecoder().decode(WatchPayload.self, from: data)
        }
        selectedProfileID = UserDefaults.standard.string(forKey: Self.selectedKey).flatMap(UUID.init)
    }

    var profiles: [ProfileSnapshot] { payload?.profiles ?? [] }

    var activeProfile: ProfileSnapshot? {
        profiles.first { $0.id == selectedProfileID }
            ?? profiles.first { $0.id == payload?.activeProfileID }
            ?? profiles.first
    }

    var rangeUnit: RangeUnitW { RangeUnitW(rawValue: payload?.rangeUnitRaw ?? "yards") ?? .yards }
    var maxRangeYd: Double { min(max(payload?.maxRangeYd ?? 1000, 300), 2500) }

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    private func apply(_ new: WatchPayload?) {
        guard let new else { return }
        payload = new
        if let data = try? JSONEncoder().encode(new) {
            UserDefaults.standard.set(data, forKey: Self.payloadKey)
        }
        // Follow the phone's active profile unless the user picked one on the watch that still exists.
        if let sel = selectedProfileID, !new.profiles.contains(where: { $0.id == sel }) { selectedProfileID = nil }
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        let decoded = WatchPayload.decode(session.receivedApplicationContext)
        Task { @MainActor in apply(decoded) }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
        let decoded = WatchPayload.decode(context)
        Task { @MainActor in apply(decoded) }
    }
}

enum RangeUnitW: String {
    case yards, meters
    var abbreviation: String { self == .yards ? "yd" : "m" }
    func display(_ yards: Double) -> Double { self == .yards ? yards : yards * 0.9144 }
    func toYards(_ value: Double) -> Double { self == .yards ? value : value / 0.9144 }
}
