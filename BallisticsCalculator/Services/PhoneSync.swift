import Foundation
import SwiftData
import SwiftUI
import WatchConnectivity
import os

private let log = Logger(subsystem: "com.tamaracksoftware.ballistics", category: "WatchSync")

/// Pushes profiles to the Apple Watch app and saves shots recorded on it.
/// Profiles go by application context, so the watch always gets the latest
/// snapshot even if it wasn't reachable when the change was made; shots come
/// back by user info transfers, which queue until the phone is in range.
@Observable
final class PhoneSync: NSObject, WCSessionDelegate {
    static let shared = PhoneSync()
    private static let sentAtKey = "sentAt"
    private var lastSent: WatchPayload?
    private var pending: WatchPayload?
    /// Where shots from the watch are saved; set before activation so queued transfers have a home.
    private var container: ModelContainer?

    func activate(container: ModelContainer) {
        self.container = container
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(_ payload: WatchPayload) {
        guard WCSession.isSupported(), payload != lastSent else { return }
        let session = WCSession.default
        // Hold the latest payload until the session is ready and the watch app exists;
        // activation and watch-state callbacks retry it.
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else {
            log.info("Holding \(payload.profiles.count) profiles (activated: \(session.activationState == .activated), paired: \(session.isPaired), installed: \(session.isWatchAppInstalled))")
            pending = payload
            return
        }
        do {
            // The system skips a context identical to the last one, so a freshly installed
            // watch app (with no cached profiles) would never get them. The send time makes
            // the first send of each launch differ; the watch ignores it.
            var context = try payload.encoded()
            context[Self.sentAtKey] = Date().timeIntervalSince1970
            try session.updateApplicationContext(context)
            lastSent = payload
            pending = nil
            log.info("Sent \(payload.profiles.count) profiles to watch")
        } catch {
            log.error("Send failed: \(error.localizedDescription)")
            pending = payload
        }
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        Task { @MainActor in
            if let pending { send(pending) }
        }
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        // Watch app was just installed or the watch re-paired: resend.
        Task { @MainActor in
            if let next = pending ?? lastSent { lastSent = nil; send(next) }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        let shot = WatchShot.decode(userInfo)
        Task { @MainActor in
            guard let shot, let container else {
                log.error("Dropped watch user info (decoded: \(shot != nil))")
                return
            }
            Self.save(shot, in: container.mainContext)
        }
    }

    /// Adds a watch shot to the shot log. Returns nil when it was already saved,
    /// since a transfer can be delivered again after a relaunch.
    @discardableResult
    static func save(_ watchShot: WatchShot, in context: ModelContext) -> RecordedShot? {
        let id = watchShot.id
        let existing = (try? context.fetchCount(FetchDescriptor<RecordedShot>(predicate: #Predicate { $0.id == id }))) ?? 0
        guard existing == 0 else { return nil }
        let shot = ShotLog.record(watchShot.draft, outcome: .unsure, notes: "", in: context, at: watchShot.takenAt)
        shot.id = id
        do {
            try context.save()
            log.info("Saved shot from watch: \(Int(watchShot.draft.rangeYd)) yd at \(Int(watchShot.draft.bearingDeg))°")
        } catch {
            log.error("Saving watch shot failed: \(error.localizedDescription)")
        }
        return shot
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
}

extension ShootingProfile {
    /// Flattened copy for the watch; nil until rifle, scope and cartridge are set.
    var watchSnapshot: ProfileSnapshot? {
        guard let rifle, let scope, let cartridge else { return nil }
        let mag = scope.magnificationRange
        return ProfileSnapshot(
            id: id, name: displayName,
            rifleName: rifle.displayName, scopeName: scope.displayName, cartridgeName: cartridge.displayName,
            muzzleVelocityFps: measuredMuzzleVelocityFps ?? cartridge.muzzleVelocityFps,
            mvReferenceTempF: cartridge.mvReferenceTempF, mvTempSensitivity: cartridge.mvTempSensitivity,
            ballisticCoefficient: cartridge.ballisticCoefficient, dragModelRaw: cartridge.dragModelRaw,
            bulletWeightGr: cartridge.bulletWeightGr, bulletDiameterIn: cartridge.bulletDiameterIn,
            bulletLengthIn: cartridge.bulletLengthIn,
            twistRateIn: rifle.twistRateIn, twistRightHand: rifle.twistRightHand,
            sightHeightIn: scope.sightHeightIn, adjustmentUnitRaw: scope.adjustmentUnitRaw,
            clickValue: scope.clickStep, maxElevation: scope.maxElevation,
            bdcReticleRaw: scope.bdcReticleRaw, bdcCalibratedPower: scope.bdcCalibratedPower,
            magnificationMin: mag?.min ?? scope.bdcCalibratedPower, magnificationMax: mag?.max ?? scope.bdcCalibratedPower,
            zeroRangeYd: zeroRangeYd, zeroTempF: zeroTempF, zeroPressureInHg: zeroPressureInHg,
            zeroHumidityPercent: zeroHumidityPercent
        )
    }
}

/// Invisible view that re-sends to the watch whenever profiles or settings change.
struct WatchSyncBridge: View {
    @Query(sort: \ShootingProfile.name) private var profiles: [ShootingProfile]
    @AppStorage("activeProfileID") private var activeProfileID = ""
    @AppStorage("rangeUnit") private var rangeUnit: RangeUnit = .yards
    @AppStorage("maxRangeYd") private var maxRangeYd = 1500.0

    var body: some View {
        let payload = WatchPayload(
            profiles: profiles.compactMap(\.watchSnapshot),
            activeProfileID: UUID(uuidString: activeProfileID) ?? profiles.first?.id,
            rangeUnitRaw: rangeUnit.rawValue,
            maxRangeYd: MaxRange.clamped(maxRangeYd)
        )
        Color.clear
            .frame(width: 0, height: 0)
            .task(id: payload) { PhoneSync.shared.send(payload) }
    }
}
