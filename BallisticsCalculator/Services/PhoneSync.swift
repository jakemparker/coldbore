import Foundation
import SwiftData
import SwiftUI
import WatchConnectivity
import os

private let log = Logger(subsystem: "com.tamaracksoftware.ballistics", category: "WatchSync")

/// Pushes profiles to the Apple Watch app. Uses application context, so the
/// watch always gets the latest snapshot, even if it wasn't reachable when
/// the change was made.
@Observable
final class PhoneSync: NSObject, WCSessionDelegate {
    static let shared = PhoneSync()
    private var lastSent: WatchPayload?
    private var pending: WatchPayload?

    func activate() {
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
            try session.updateApplicationContext(payload.encoded())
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
