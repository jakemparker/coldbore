import Foundation
import SwiftData

/// Seeds one example setup on first launch so the app is usable immediately.
enum SampleData {
    static func seedIfNeeded(_ context: ModelContext) {
        let count = (try? context.fetchCount(FetchDescriptor<ShootingProfile>())) ?? 0
        guard count == 0, !UserDefaults.standard.bool(forKey: "didSeedSampleData") else { return }

        let rifle = Rifle(name: "Tikka T3x Tac A1", manufacturer: "Tikka", model: "T3x TAC A1",
                          caliber: "6.5 Creedmoor", barrelLengthIn: 24, twistRateIn: 8)
        let scope = Scope(name: "Vortex Razor HD Gen III", manufacturer: "Vortex", model: "Razor HD Gen III",
                          magnification: "6-36x56", adjustmentUnit: .mrad, clickValue: 0.1,
                          sightHeightIn: 1.6, maxElevation: 28, reticle: "EBR-7D")
        let cartridge = Cartridge(name: "Hornady 140 ELD Match", manufacturer: "Hornady",
                                  caliber: "6.5 Creedmoor", bulletName: "ELD Match",
                                  bulletWeightGr: 140, bulletDiameterIn: 0.264, bulletLengthIn: 1.41,
                                  ballisticCoefficient: 0.315, dragModel: .g7, muzzleVelocityFps: 2710,
                                  mvReferenceTempF: 59, mvTempSensitivity: 0.9)
        let profile = ShootingProfile(name: "6.5 CM Match", rifle: rifle, scope: scope,
                                      cartridge: cartridge, zeroRangeYd: 100)

        context.insert(rifle)
        context.insert(scope)
        context.insert(cartridge)
        context.insert(profile)
        try? context.save()
        UserDefaults.standard.set(true, forKey: "didSeedSampleData")
    }

    /// Scopes saved before BDC support existed: recognize Dead-Hold reticles by name.
    static func upgradeScopes(_ context: ModelContext) {
        guard let scopes = try? context.fetch(FetchDescriptor<Scope>()) else { return }
        var changed = false
        for scope in scopes where scope.bdcReticle == .none {
            let reticle = scope.reticle.lowercased()
            if "\(scope.model) \(scope.reticle)".lowercased().contains("ar-bdc3") {
                scope.bdcReticle = .arBDC3
                if scope.reticle.isEmpty { scope.reticle = BDCReticle.arBDC3.displayName }
                changed = true
                continue
            }
            // Vortex hunting models named "… BDC" ship with Dead-Hold; AR-BDC and other brands' BDCs differ.
            let deadHoldModel = scope.manufacturer == "Vortex" && scope.model.hasSuffix(" BDC")
            if reticle.contains("dead-hold") || reticle.contains("deadhold") || deadHoldModel {
                scope.bdcReticle = .deadHoldMOA
                if scope.reticle.isEmpty || scope.reticle.lowercased().contains("dead-hold") {
                    scope.reticle = BDCReticle.deadHoldMOA.displayName
                }
                changed = true
            }
        }
        if changed { try? context.save() }
    }

    /// Mil-spec AR rail (1.21″ over bore) + Vortex 30 mm cantilever CM-202 (1.59″ to scope center).
    static let cantileverSightHeight = 2.8

    /// The AR-556 profile first shipped with a generic 2.6″ sight height; Jake's
    /// Strike Eagle sits on a Vortex cantilever. Bump it once, unless already edited.
    static func fixARSightHeight(_ context: ModelContext) {
        let key = "didFixARSightHeightV1"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        let profiles = (try? context.fetch(FetchDescriptor<ShootingProfile>())) ?? []
        for profile in profiles where profile.name == "AR-556" {
            if let scope = profile.scope, scope.model == "Strike Eagle AR-BDC3", abs(scope.sightHeightIn - 2.6) < 0.001 {
                scope.sightHeightIn = cantileverSightHeight
                scope.notes = "Vortex 30 mm cantilever mount (1.59″) on mil-spec AR rail (1.21″)."
            }
        }
        try? context.save()
        UserDefaults.standard.set(true, forKey: key)
    }

    /// Jake's 22″ .308 with a Viper HS BDC, added once. Bullet weight wasn't given;
    /// 165 gr matches a G1 .446 load at 2,650 fps.
    static func seed308With22InchIfNeeded(_ context: ModelContext) {
        let key = "didSeed308x22V1"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        guard let scope = EquipmentLibrary.scopes
            .first(where: { $0.model == "Viper HS BDC" && $0.magnification == "2.5-10x44" })?.make()
        else { return }
        scope.sightHeightIn = 1.5

        let rifle = Rifle(name: ".308 Win 22″", caliber: ".308 Win", barrelLengthIn: 22, twistRateIn: 10)
        let ammo = Cartridge(name: ".308 165 gr (G1 .446)", caliber: ".308 Win", bulletName: "165 gr",
                             bulletWeightGr: 165, bulletDiameterIn: 0.308, bulletLengthIn: 1.15,
                             ballisticCoefficient: 0.446, dragModel: .g1, muzzleVelocityFps: 2650)
        let profile = ShootingProfile(name: ".308 22″ Viper", rifle: rifle, scope: scope, cartridge: ammo, zeroRangeYd: 175)

        context.insert(rifle)
        context.insert(scope)
        context.insert(ammo)
        context.insert(profile)
        try? context.save()
        UserDefaults.standard.set(true, forKey: key)
    }

    /// Jake's AR-556 setup, added once.
    static func seedARSetupIfNeeded(_ context: ModelContext) {
        let key = "didSeedARSetupV1"
        guard !UserDefaults.standard.bool(forKey: key) else { return }

        guard let rifle = EquipmentLibrary.rifles.first(where: { $0.manufacturer == "Ruger" && $0.model == "AR-556" })?.make(),
              let scope = EquipmentLibrary.scopes.first(where: { $0.model == "Strike Eagle AR-BDC3" && $0.magnification == "1-8x24" })?.make(),
              let ammo = EquipmentLibrary.cartridges.first(where: { $0.bullet == "FMJ (XM193)" })?.make()
        else { return }
        scope.sightHeightIn = cantileverSightHeight

        let profile = ShootingProfile(name: "AR-556", rifle: rifle, scope: scope, cartridge: ammo, zeroRangeYd: 200)
        [rifle].forEach(context.insert)
        [scope].forEach(context.insert)
        [ammo].forEach(context.insert)
        context.insert(profile)
        try? context.save()
        UserDefaults.standard.set(true, forKey: key)
    }

    /// Jake's two hunting rifles, added once on first launch after this version installs.
    static func seedPersonalSetupsIfNeeded(_ context: ModelContext) {
        let key = "didSeedPersonalSetupsV1"
        guard !UserDefaults.standard.bool(forKey: key) else { return }

        func preset<T>(_ list: [T], _ match: (T) -> Bool) -> T { list.first(where: match)! }

        let rifle65 = preset(EquipmentLibrary.rifles) { $0.model == "Vanguard" && $0.caliber == "6.5 Creedmoor" }.make()
        let scope65 = preset(EquipmentLibrary.scopes) { $0.model == "Crossfire II BDC" }.make()
        let ammo65 = preset(EquipmentLibrary.cartridges) { $0.caliber == "6.5 Creedmoor" && $0.bullet == "ELD-X" }.make()

        let rifle308 = preset(EquipmentLibrary.rifles) { $0.model == "Vanguard" && $0.caliber == ".308 Win" }.make()
        let scope308 = preset(EquipmentLibrary.scopes) { $0.model == "Diamondback BDC" }.make()
        let ammo308 = preset(EquipmentLibrary.cartridges) { $0.line == "Fusion" && $0.caliber == ".308 Win" }.make()

        for scope in [scope65, scope308] {
            scope.sightHeightIn = 1.5
        }

        let profile65 = ShootingProfile(name: "6.5 CM Vanguard", rifle: rifle65, scope: scope65,
                                        cartridge: ammo65, zeroRangeYd: 100)
        let profile308 = ShootingProfile(name: ".308 Vanguard", rifle: rifle308, scope: scope308,
                                         cartridge: ammo308, zeroRangeYd: 100)

        [rifle65, rifle308].forEach(context.insert)
        [scope65, scope308].forEach(context.insert)
        [ammo65, ammo308].forEach(context.insert)
        [profile65, profile308].forEach(context.insert)
        try? context.save()

        UserDefaults.standard.set(profile65.id.uuidString, forKey: "activeProfileID")
        UserDefaults.standard.set(true, forKey: key)
    }
}
