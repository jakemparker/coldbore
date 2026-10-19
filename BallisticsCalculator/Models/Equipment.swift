import Foundation
import SwiftData

@Model
final class Rifle {
    var id: UUID = UUID()
    var name: String = ""
    var manufacturer: String = ""
    var model: String = ""
    var caliber: String = ""
    var barrelLengthIn: Double = 24
    var twistRateIn: Double = 8
    var twistRightHand: Bool = true
    var notes: String = ""
    var createdAt: Date = Date()

    @Relationship(deleteRule: .nullify, inverse: \ShootingProfile.rifle)
    var profiles: [ShootingProfile]? = []

    init(name: String = "", manufacturer: String = "", model: String = "", caliber: String = "",
         barrelLengthIn: Double = 24, twistRateIn: Double = 8, twistRightHand: Bool = true) {
        self.name = name
        self.manufacturer = manufacturer
        self.model = model
        self.caliber = caliber
        self.barrelLengthIn = barrelLengthIn
        self.twistRateIn = twistRateIn
        self.twistRightHand = twistRightHand
    }

    var displayName: String { name.isEmpty ? [manufacturer, model].filter { !$0.isEmpty }.joined(separator: " ") : name }
    var specSummary: String {
        "\(caliber.isEmpty ? "" : caliber + " · ")\(barrelLengthIn.formatted())\" · 1:\(twistRateIn.formatted()) \(twistRightHand ? "RH" : "LH")"
    }
}

@Model
final class Scope {
    var id: UUID = UUID()
    var name: String = ""
    var manufacturer: String = ""
    var model: String = ""
    var magnification: String = ""
    var adjustmentUnitRaw: String = AngularUnit.mrad.rawValue
    var clickValue: Double = 0.1
    var sightHeightIn: Double = 1.5
    var maxElevation: Double = 0          // in adjustment units; 0 = unknown
    var reticle: String = ""
    /// Holdover reticle type (see BDCReticle); empty = none.
    var bdcReticleRaw: String = ""
    /// Power at which the BDC marks are true (SFP). 0 = use the scope's max power.
    var bdcCalibratedMagnification: Double = 0
    var notes: String = ""
    var createdAt: Date = Date()

    @Relationship(deleteRule: .nullify, inverse: \ShootingProfile.scope)
    var profiles: [ShootingProfile]? = []

    init(name: String = "", manufacturer: String = "", model: String = "", magnification: String = "",
         adjustmentUnit: AngularUnit = .mrad, clickValue: Double = 0.1, sightHeightIn: Double = 1.5,
         maxElevation: Double = 0, reticle: String = "") {
        self.name = name
        self.manufacturer = manufacturer
        self.model = model
        self.magnification = magnification
        self.adjustmentUnitRaw = adjustmentUnit.rawValue
        self.clickValue = clickValue
        self.sightHeightIn = sightHeightIn
        self.maxElevation = maxElevation
        self.reticle = reticle
    }

    /// Click value guarded against 0/negative so click counts never divide by zero.
    var clickStep: Double {
        clickValue > 0 ? clickValue : (adjustmentUnit == .mrad ? 0.1 : 0.25)
    }

    var bdcReticle: BDCReticle {
        get { BDCReticle(rawValue: bdcReticleRaw) ?? .none }
        set { bdcReticleRaw = newValue.rawValue }
    }

    var magnificationRange: (min: Double, max: Double)? { parseMagnification(magnification) }

    var bdcCalibratedPower: Double {
        bdcCalibratedMagnification > 0 ? bdcCalibratedMagnification
            : (bdcReticle.calibratedPower ?? magnificationRange?.max ?? 1)
    }

    var adjustmentUnit: AngularUnit {
        get { AngularUnit(rawValue: adjustmentUnitRaw) ?? .mrad }
        set { adjustmentUnitRaw = newValue.rawValue }
    }

    var displayName: String { name.isEmpty ? [manufacturer, model].filter { !$0.isEmpty }.joined(separator: " ") : name }
    var specSummary: String {
        "\(magnification.isEmpty ? "" : magnification + " · ")\(clickValue.formatted()) \(adjustmentUnit.shortLabel)/click · \(sightHeightIn.formatted())\" height"
    }
}

@Model
final class Cartridge {
    var id: UUID = UUID()
    var name: String = ""
    var manufacturer: String = ""
    var caliber: String = ""
    var bulletName: String = ""
    var bulletWeightGr: Double = 140
    var bulletDiameterIn: Double = 0.264
    var bulletLengthIn: Double = 0
    var ballisticCoefficient: Double = 0.3
    var dragModelRaw: String = DragModel.g7.rawValue
    var muzzleVelocityFps: Double = 2700
    var mvReferenceTempF: Double = 59
    var mvTempSensitivity: Double = 0     // fps per °F
    var notes: String = ""
    var createdAt: Date = Date()

    @Relationship(deleteRule: .nullify, inverse: \ShootingProfile.cartridge)
    var profiles: [ShootingProfile]? = []

    init(name: String = "", manufacturer: String = "", caliber: String = "", bulletName: String = "",
         bulletWeightGr: Double = 140, bulletDiameterIn: Double = 0.264, bulletLengthIn: Double = 0,
         ballisticCoefficient: Double = 0.3, dragModel: DragModel = .g7, muzzleVelocityFps: Double = 2700,
         mvReferenceTempF: Double = 59, mvTempSensitivity: Double = 0) {
        self.name = name
        self.manufacturer = manufacturer
        self.caliber = caliber
        self.bulletName = bulletName
        self.bulletWeightGr = bulletWeightGr
        self.bulletDiameterIn = bulletDiameterIn
        self.bulletLengthIn = bulletLengthIn
        self.ballisticCoefficient = ballisticCoefficient
        self.dragModelRaw = dragModel.rawValue
        self.muzzleVelocityFps = muzzleVelocityFps
        self.mvReferenceTempF = mvReferenceTempF
        self.mvTempSensitivity = mvTempSensitivity
    }

    var dragModel: DragModel {
        get { DragModel(rawValue: dragModelRaw) ?? .g7 }
        set { dragModelRaw = newValue.rawValue }
    }

    var displayName: String { name.isEmpty ? [manufacturer, caliber, bulletName].filter { !$0.isEmpty }.joined(separator: " ") : name }
    var specSummary: String {
        "\(bulletWeightGr.formatted()) gr · \(dragModel.rawValue) \(ballisticCoefficient.formatted()) · \(muzzleVelocityFps.formatted()) fps"
    }
}
