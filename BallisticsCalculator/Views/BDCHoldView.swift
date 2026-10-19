import SwiftUI

/// Hold points for both axes at the given scope power.
struct BDCHoldPair {
    let elevation: BDCHold
    let windage: BDCHold?
    let windRight: Bool
    let dialClicks: Int          // clicks to dial instead when beyond the reticle
    let windMOA: Double

    init?(scope: Scope, point: TrajectoryPoint, power: Double) {
        let reticle = scope.bdcReticle
        guard reticle != .none, power > 0 else { return nil }
        let scale = scope.bdcCalibratedPower / power
        let elevMOA = point.elevation(.moa)
        let windMOA = point.windage(.moa)
        guard let elevation = BDCHold.compute(correctionMOA: elevMOA, marks: reticle.elevationMarks,
                                              scale: scale, rangeYd: point.rangeYd) else { return nil }
        self.elevation = elevation
        self.windMOA = windMOA
        windRight = windMOA >= 0
        let wind = BDCHold.compute(correctionMOA: abs(windMOA), marks: reticle.windageMarks, scale: scale, rangeYd: point.rangeYd)
        windage = wind?.reticlePosition == 0 || wind?.markName == reticle.windageMarks.first?.name ? nil : wind
        dialClicks = Int((point.elevation(scope.adjustmentUnit) / scope.clickValue).rounded())
    }

    /// Short text for tables: "2nd hashmark ↓1.2″ · wind 1st hash R".
    var compact: String {
        var s = elevation.beyondReticle ? "Dial \(dialClicks)c" : "\(elevation.markName) \(BDCHoldPair.missText(elevation.missInches, up: "↑", down: "↓"))"
        if let windage {
            s += " · wind \(windage.beyondReticle ? "past bar" : windage.markName) \(windRight ? "R" : "L")"
        }
        return s
    }

    static func missText(_ inches: Double, up: String, down: String) -> String {
        abs(inches) < 0.5 ? "" : "\(inches > 0 ? up : down)\(abs(inches).fmt(1))″"
    }
}

struct BDCHoldSection: View {
    @Environment(SessionModel.self) private var session
    let scope: Scope
    let point: TrajectoryPoint

    var body: some View {
        let range = scope.magnificationRange ?? (scope.bdcCalibratedPower, scope.bdcCalibratedPower)
        let calibrated = scope.bdcCalibratedPower
        let power = min(max(session.bdcMagnification ?? calibrated, range.min), range.max)

        if let hold = BDCHoldPair(scope: scope, point: point, power: power) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("BDC HOLD").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    Spacer()
                    Text("Dead-Hold BDC").font(.caption2).foregroundStyle(.secondary)
                }

                HStack(alignment: .top, spacing: 16) {
                    ReticleDiagram(reticle: scope.bdcReticle,
                                   elevation: hold.elevation.reticlePosition,
                                   windage: hold.windage == nil ? 0 : (hold.windRight ? 1 : -1) * hold.windage!.reticlePosition)
                        .frame(width: 128, height: 128)

                    VStack(alignment: .leading, spacing: 10) {
                        elevationText(hold)
                        windText(hold)
                    }
                    Spacer(minLength: 0)
                }

                HStack {
                    Text("Scope power").font(.subheadline)
                    Spacer()
                    Stepper(value: Binding(get: { power }, set: { session.bdcMagnification = $0 }),
                            in: range.min...range.max, step: 1) {
                        Text("\(power.fmt(0))x").font(.subheadline.monospacedDigit().weight(.semibold))
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    .fixedSize()
                }
                if abs(power - calibrated) > 0.01 {
                    Label("Marks are true at \(calibrated.fmt(0))x — holds above are rescaled for \(power.fmt(0))x.",
                          systemImage: "info.circle")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private func elevationText(_ hold: BDCHoldPair) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("ELEVATION").font(.caption2).foregroundStyle(.secondary)
            if hold.elevation.beyondReticle {
                Text("Past bottom post").font(.headline)
                Text("Dial \(hold.dialClicks) clicks up, then hold center").font(.caption).foregroundStyle(.orange)
            } else {
                Text(hold.elevation.markName).font(.headline)
                Text(missDescription(hold.elevation.missInches, high: "high", low: "low"))
                    .font(.caption).foregroundStyle(abs(hold.elevation.missInches) > 4 ? .orange : .secondary)
                if abs(hold.elevation.missInches) > 4 {
                    Text("or dial \(hold.dialClicks) clicks up").font(.caption).foregroundStyle(.orange)
                }
            }
        }
    }

    @ViewBuilder
    private func windText(_ hold: BDCHoldPair) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("WIND").font(.caption2).foregroundStyle(.secondary)
            if let w = hold.windage {
                let side = hold.windRight ? "right" : "left"
                Text(w.beyondReticle ? "Past heavy bar \(side)" : "\(w.markName) \(side)").font(.headline)
                Text(w.beyondReticle
                     ? "Hold \(hold.windMOA.magnitude.fmt(1)) MOA \(side)"
                     : missDescription(w.missInches, high: side, low: hold.windRight ? "left" : "right"))
                    .font(.caption).foregroundStyle(w.beyondReticle ? .orange : .secondary)
            } else {
                Text("No hold").font(.headline)
                Text("1.5″ or less drift").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func missDescription(_ inches: Double, high: String, low: String) -> String {
        abs(inches) < 0.5 ? "On the mark" : "Impact ≈ \(abs(inches).fmt(1))″ \(inches > 0 ? high : low)"
    }
}

/// Simplified Dead-Hold BDC drawing with the computed hold point.
struct ReticleDiagram: View {
    let reticle: BDCReticle
    /// Hold position in reticle MOA (down positive / right positive).
    let elevation: Double
    let windage: Double

    var body: some View {
        Canvas { ctx, size in
            let r = min(size.width, size.height) / 2
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let field = 13.0                      // MOA from center to edge
            let k = r / field
            let line = GraphicsContext.Shading.color(.primary)

            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)),
                       with: .color(.secondary.opacity(0.5)), lineWidth: 1)
            ctx.clip(to: Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)))

            func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: c.x + x * k, y: c.y + y * k) }
            func seg(_ a: CGPoint, _ b: CGPoint, _ w: CGFloat) {
                var path = Path(); path.move(to: a); path.addLine(to: b)
                ctx.stroke(path, with: line, lineWidth: w)
            }

            // Fine crosshair + heavy outer posts.
            seg(p(-8, 0), p(8, 0), 1)
            seg(p(0, -8), p(0, 11), 1)
            seg(p(-field, 0), p(-8, 0), 4)
            seg(p(8, 0), p(field, 0), 4)
            seg(p(0, -field), p(0, -8), 4)
            seg(p(0, 11), p(0, field), 4)

            for m in reticle.windageMarks where m.moa > 0 && m.moa < 8 {
                seg(p(m.moa, -0.7), p(m.moa, 0.7), 1)
                seg(p(-m.moa, -0.7), p(-m.moa, 0.7), 1)
            }
            for m in reticle.elevationMarks where m.moa > 0 && m.moa < 11 {
                seg(p(-1, m.moa), p(1, m.moa), 1.5)
            }

            // Hold point.
            let hold = p(min(windage, field - 1) * 1, min(elevation, field - 1))
            let dot = CGRect(x: hold.x - 5, y: hold.y - 5, width: 10, height: 10)
            ctx.fill(Path(ellipseIn: dot), with: .color(.orange))
            ctx.stroke(Path(ellipseIn: dot.insetBy(dx: -3, dy: -3)), with: .color(.orange.opacity(0.5)), lineWidth: 1.5)
        }
        .accessibilityLabel("Reticle hold diagram")
    }
}
