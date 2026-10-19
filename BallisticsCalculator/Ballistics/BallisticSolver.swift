import Foundation

nonisolated enum AngularUnit: String, Codable, CaseIterable, Identifiable, Sendable {
    case moa = "MOA"
    case mrad = "MRAD"

    var id: String { rawValue }
    var shortLabel: String { self == .moa ? "MOA" : "mil" }

    func fromRadians(_ radians: Double) -> Double {
        self == .moa ? radians * 10_800 / .pi : radians * 1_000
    }
}

/// Everything the solver needs for one shot. Imperial units at the edges
/// (that's how shooters enter data); SI internally.
nonisolated struct ShotParameters: Sendable {
    // Projectile
    var muzzleVelocityFps: Double
    var ballisticCoefficient: Double
    var dragModel: DragModel
    var bulletWeightGr: Double
    var bulletDiameterIn: Double
    var bulletLengthIn: Double          // 0 disables spin drift / aero jump

    // Rifle & optic
    var twistRateIn: Double             // inches per turn
    var twistRightHand: Bool
    var sightHeightIn: Double
    var zeroRangeYd: Double
    var zeroAtmosphere: Atmosphere = .standard

    // Conditions
    var atmosphere: Atmosphere = .standard
    var windSpeedMph: Double = 0
    /// Direction the wind blows *from*, relative to the line of fire.
    /// 0° = headwind, 90° = from the right, 180° = tailwind, 270° = from the left.
    var windFromRelativeDeg: Double = 0
    var lookAngleDeg: Double = 0        // + uphill, − downhill

    // Earth rotation (optional — needs latitude and true azimuth)
    var latitudeDeg: Double? = nil
    var azimuthDeg: Double? = nil
}

nonisolated struct TrajectoryPoint: Identifiable, Sendable {
    var id: Double { rangeYd }
    let rangeYd: Double
    let timeOfFlight: Double            // seconds
    let velocityFps: Double
    let energyFtLb: Double
    let dropIn: Double                  // relative to line of sight; negative = below
    let windageIn: Double               // positive = impact right of aim
    let mach: Double

    /// Angular correction to dial. Positive elevation = dial UP, positive windage = dial RIGHT.
    func elevation(_ unit: AngularUnit) -> Double {
        unit.fromRadians(atan2(-dropIn, rangeYd * 36))
    }

    func windage(_ unit: AngularUnit) -> Double {
        unit.fromRadians(atan2(-windageIn, rangeYd * 36))
    }
}

nonisolated struct BallisticSolution: Sendable {
    let points: [TrajectoryPoint]
    let zeroAngleMOA: Double
    let stabilityFactor: Double?
    let crosswindMph: Double            // + = from the right
    let headwindMph: Double             // + = into the shooter's face
    let muzzleVelocityFps: Double

    func point(at rangeYd: Double) -> TrajectoryPoint? {
        points.first { abs($0.rangeYd - rangeYd) < 0.01 }
    }
}

nonisolated enum BallisticSolver {
    private static let gravity = 9.80665
    private static let earthRotation = 7.292115e-5
    private static let yardToM = 0.9144
    private static let ftToM = 0.3048
    private static let inToM = 0.0254
    private static let mphToMs = 0.44704
    private static let bcToSI = 703.06958     // lb/in² → kg/m²

    /// Solves the trajectory and samples it at every requested range (yards).
    static func solve(_ p: ShotParameters, ranges: [Double]) -> BallisticSolution {
        let zeroAngle = zeroAngle(for: p)
        let sortedRanges = ranges.filter { $0 > 0 }.sorted()

        let rel = p.windFromRelativeDeg * .pi / 180
        let windMs = p.windSpeedMph * mphToMs
        // Air moves *toward* the opposite of where it blows from.
        let wind = SIMD3(-windMs * cos(rel), 0, -windMs * sin(rel))

        let sg = stabilityFactor(p)
        var points = integrate(
            p, launchAngle: zeroAngle, atmosphere: p.atmosphere, wind: wind,
            lookAngleDeg: p.lookAngleDeg, coriolis: coriolisVector(p), ranges: sortedRanges
        )

        // Spin drift (Litz) and aerodynamic jump from crosswind.
        if let sg {
            let direction: Double = p.twistRightHand ? 1 : -1
            let calibers = p.bulletLengthIn / p.bulletDiameterIn
            let crossFromRightMph = p.windSpeedMph * sin(rel)
            let jumpMOAPerMph = 0.01 * sg - 0.0024 * calibers + 0.032
            let jumpRad = -direction * jumpMOAPerMph * crossFromRightMph * .pi / 10_800

            points = points.map { pt in
                let spin = direction * 1.25 * (sg + 1.2) * pow(pt.timeOfFlight, 1.83)
                let jump = tan(jumpRad) * pt.rangeYd * 36
                return TrajectoryPoint(
                    rangeYd: pt.rangeYd, timeOfFlight: pt.timeOfFlight, velocityFps: pt.velocityFps,
                    energyFtLb: pt.energyFtLb, dropIn: pt.dropIn + jump,
                    windageIn: pt.windageIn + spin, mach: pt.mach
                )
            }
        }

        return BallisticSolution(
            points: points,
            zeroAngleMOA: AngularUnit.moa.fromRadians(zeroAngle),
            stabilityFactor: sg,
            crosswindMph: p.windSpeedMph * sin(rel),
            headwindMph: p.windSpeedMph * cos(rel),
            muzzleVelocityFps: p.muzzleVelocityFps
        )
    }

    /// Bore angle (radians, relative to line of sight) that puts the bullet on
    /// the line of sight at the zero range under the zero atmosphere.
    static func zeroAngle(for p: ShotParameters) -> Double {
        let zeroM = p.zeroRangeYd * yardToM
        var angle = 0.0
        for _ in 0..<25 {
            let pts = integrate(
                p, launchAngle: angle, atmosphere: p.zeroAtmosphere, wind: .zero,
                lookAngleDeg: 0, coriolis: .zero, ranges: [p.zeroRangeYd]
            )
            guard let hit = pts.first else { break }
            let errorM = hit.dropIn * inToM
            if abs(errorM) < 1e-6 { break }
            angle -= errorM / zeroM
        }
        return angle
    }

    /// Miller stability factor, corrected for velocity and air density.
    static func stabilityFactor(_ p: ShotParameters) -> Double? {
        guard p.bulletLengthIn > 0, p.bulletDiameterIn > 0, p.twistRateIn > 0 else { return nil }
        let d = p.bulletDiameterIn
        let t = p.twistRateIn / d
        let l = p.bulletLengthIn / d
        let base = 30 * p.bulletWeightGr / (t * t * pow(d, 3) * l * (1 + l * l))
        let velocity = pow(p.muzzleVelocityFps / 2800, 1.0 / 3.0)
        let air = (p.atmosphere.temperatureF + 460) / 519 * (29.92 / p.atmosphere.stationPressureInHg)
        return base * velocity * air
    }

    // MARK: - Integration

    private static func coriolisVector(_ p: ShotParameters) -> SIMD3<Double> {
        guard let lat = p.latitudeDeg, let az = p.azimuthDeg else { return .zero }
        let phi = lat * .pi / 180
        let a = az * .pi / 180
        // Earth's rotation in the shot frame: x downrange, y up, z right.
        return SIMD3(
            earthRotation * cos(phi) * cos(a),
            earthRotation * sin(phi),
            -earthRotation * cos(phi) * sin(a)
        )
    }

    private static func integrate(
        _ p: ShotParameters,
        launchAngle: Double,
        atmosphere: Atmosphere,
        wind: SIMD3<Double>,
        lookAngleDeg: Double,
        coriolis omega: SIMD3<Double>,
        ranges: [Double]
    ) -> [TrajectoryPoint] {
        guard !ranges.isEmpty, p.ballisticCoefficient > 0, p.muzzleVelocityFps > 0 else { return [] }

        let rho = atmosphere.airDensity
        let sos = atmosphere.speedOfSound
        let dragK = .pi * rho / (8 * p.ballisticCoefficient * bcToSI)
        let look = lookAngleDeg * .pi / 180
        // Frame is aligned with the line of sight, so gravity tilts on an incline.
        let g = SIMD3(-gravity * sin(look), -gravity * cos(look), 0)

        func accel(_ v: SIMD3<Double>) -> SIMD3<Double> {
            let vRel = v - wind
            let speed = (vRel * vRel).sum().squareRoot()
            let cd = DragTables.dragCoefficient(p.dragModel, mach: speed / sos)
            let drag = -dragK * cd * speed * vRel
            let cor = -2 * cross(omega, v)
            return drag + g + cor
        }

        let v0 = p.muzzleVelocityFps * ftToM
        var pos = SIMD3(0, -p.sightHeightIn * inToM, 0)
        var vel = SIMD3(v0 * cos(launchAngle), v0 * sin(launchAngle), 0)
        var time = 0.0
        let dt = 0.0005

        var results: [TrajectoryPoint] = []
        var index = 0
        let maxTime = 10.0

        while index < ranges.count, time < maxTime {
            let prevPos = pos, prevVel = vel, prevTime = time

            // RK4 step
            let k1v = accel(vel), k1x = vel
            let k2v = accel(vel + 0.5 * dt * k1v), k2x = vel + 0.5 * dt * k1v
            let k3v = accel(vel + 0.5 * dt * k2v), k3x = vel + 0.5 * dt * k2v
            let k4v = accel(vel + dt * k3v), k4x = vel + dt * k3v
            vel += dt / 6 * (k1v + 2 * k2v + 2 * k3v + k4v)
            pos += dt / 6 * (k1x + 2 * k2x + 2 * k3x + k4x)
            time += dt

            if vel.x <= 0 { break }

            while index < ranges.count, pos.x >= ranges[index] * yardToM {
                let target = ranges[index] * yardToM
                let f = (target - prevPos.x) / (pos.x - prevPos.x)
                let iPos = prevPos + f * (pos - prevPos)
                let iVel = prevVel + f * (vel - prevVel)
                let iTime = prevTime + f * dt
                let speed = (iVel * iVel).sum().squareRoot()
                let fps = speed / ftToM
                results.append(TrajectoryPoint(
                    rangeYd: ranges[index],
                    timeOfFlight: iTime,
                    velocityFps: fps,
                    energyFtLb: p.bulletWeightGr * fps * fps / 450_240,
                    dropIn: iPos.y / inToM,
                    windageIn: iPos.z / inToM,
                    mach: speed / sos
                ))
                index += 1
            }
        }
        return results
    }

    private static func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
    }
}
