import SwiftUI

/// Hold points for both axes at the given scope power.
struct BDCHoldPair {
    let elevation: BDCHold
    let windage: BDCHold?
    let windRight: Bool
    let dialClicks: Int          // clicks to dial instead when beyond the reticle
    /// Wind correction in the reticle's unit (MOA or mil).
    let windMOA: Double
    let reticleUnit: AngularUnit
    /// False for reticles with no wind hashes on the crosshair (hold by measurement instead).
    let hasWindMarks: Bool
    let windInches: Double

    init?(scope: Scope, point: TrajectoryPoint, power: Double) {
        let reticle = scope.bdcReticle
        guard reticle != .none, power > 0 else { return nil }
        let scale = reticle.firstFocalPlane ? 1 : scope.bdcCalibratedPower / power
        let elevCorrection = point.elevation(reticle.unit)
        let windCorrection = point.windage(reticle.unit)
        guard let elevation = BDCHold.compute(correction: elevCorrection, unit: reticle.unit, marks: reticle.elevationMarks,
                                              scale: scale, rangeYd: point.rangeYd) else { return nil }
        self.elevation = elevation
        self.windMOA = windCorrection
        self.reticleUnit = reticle.unit
        windRight = windCorrection >= 0
        let wind = BDCHold.compute(correction: abs(windCorrection), unit: reticle.unit, marks: reticle.windageMarks,
                                   scale: scale, rangeYd: point.rangeYd)
        windage = !reticle.hasWindageMarks || wind?.reticlePosition == 0 || wind?.markName == reticle.windageMarks.first?.name ? nil : wind
        hasWindMarks = reticle.hasWindageMarks
        windInches = abs(point.windageIn)
        dialClicks = Int((point.elevation(scope.adjustmentUnit) / scope.clickStep).rounded())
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
                    SectionLabel("Bdc Hold")
                    Spacer()
                    Text(scope.bdcReticle.displayName).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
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

                if !scope.bdcReticle.firstFocalPlane {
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
                }
                if !scope.bdcReticle.firstFocalPlane && abs(power - calibrated) > 0.01 {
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
            SectionLabel("Elevation")
            if hold.elevation.beyondReticle {
                Text("Past bottom post").font(.display(23, .semibold, relativeTo: .headline))
                Text("Dial \(hold.dialClicks) clicks up, then hold center").font(.caption).foregroundStyle(Brand.accent)
            } else {
                Text(hold.elevation.markName).font(.display(23, .semibold, relativeTo: .headline))
                Text(missDescription(hold.elevation.missInches, high: "high", low: "low"))
                    .font(.caption).foregroundStyle(abs(hold.elevation.missInches) > 4 ? Brand.accent : Color.secondary)
                if abs(hold.elevation.missInches) > 4 {
                    Text("or dial \(hold.dialClicks) clicks up").font(.caption).foregroundStyle(Brand.accent)
                }
            }
        }
    }

    @ViewBuilder
    private func windText(_ hold: BDCHoldPair) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            SectionLabel("Wind")
            if let w = hold.windage {
                let side = hold.windRight ? "right" : "left"
                Text(w.beyondReticle ? "Past heavy bar \(side)" : "\(w.markName) \(side)").font(.display(23, .semibold, relativeTo: .headline))
                Text(w.beyondReticle
                     ? "Hold \(hold.windMOA.magnitude.fmt(1)) \(hold.reticleUnit.shortLabel) \(side)"
                     : missDescription(w.missInches, high: side, low: hold.windRight ? "left" : "right"))
                    .font(.caption).foregroundStyle(w.beyondReticle ? Brand.accent : Color.secondary)
            } else if !hold.hasWindMarks && hold.windInches > 1.5 {
                let side = hold.windRight ? "right" : "left"
                Text("Hold \(hold.windMOA.magnitude.fmt(1)) \(hold.reticleUnit.shortLabel) \(side)").font(.display(23, .semibold, relativeTo: .headline))
                Text("≈ \(hold.windInches.fmt(1))″ — no wind marks on this reticle").font(.caption).foregroundStyle(.secondary)
            } else {
                Text("No hold").font(.display(23, .semibold, relativeTo: .headline))
                Text("1.5″ or less drift").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func missDescription(_ inches: Double, high: String, low: String) -> String {
        abs(inches) < 0.5 ? "On the mark" : "Impact ≈ \(abs(inches).fmt(1))″ \(inches > 0 ? high : low)"
    }
}

/// Reticle drawing generated from the reticle's marks and posts, with the computed hold point.
struct ReticleDiagram: View {
    let reticle: BDCReticle
    /// Hold position in reticle units (down positive / right positive).
    let elevation: Double
    let windage: Double

    var body: some View {
        Canvas { ctx, size in
            let r = min(size.width, size.height) / 2
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let field = reticle.drawingExtent
            let k = r / field
            let ink = GraphicsContext.Shading.color(.primary)
            let lens = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))

            ctx.stroke(lens, with: .color(.secondary.opacity(0.5)), lineWidth: 1)
            ctx.clip(to: lens)

            func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: c.x + x * k, y: c.y + y * k) }
            func seg(_ a: CGPoint, _ b: CGPoint, _ w: CGFloat) {
                var path = Path(); path.move(to: a); path.addLine(to: b)
                ctx.stroke(path, with: ink, lineWidth: w)
            }

            // Fine crosshair to where posts begin (or the edge).
            let side = reticle.sidePost ?? field, top = reticle.topPost ?? field, bottom = reticle.bottomPost ?? field
            seg(p(-side, 0), p(side, 0), 1)
            seg(p(0, -top), p(0, bottom), 1)
            if let s = reticle.sidePost { seg(p(-field, 0), p(-s, 0), 4); seg(p(s, 0), p(field, 0), 4) }
            if let t = reticle.topPost { seg(p(0, -field), p(0, -t), 4) }
            if let b = reticle.bottomPost { seg(p(0, b), p(0, field), 4) }

            func draw(_ m: BDCReticle.Mark, at point: CGPoint, horizontal: Bool) {
                let s = m.size * k
                switch m.style {
                case .hash:
                    horizontal ? seg(CGPoint(x: point.x - s, y: point.y), CGPoint(x: point.x + s, y: point.y), 1.5)
                               : seg(CGPoint(x: point.x, y: point.y - s), CGPoint(x: point.x, y: point.y + s), 1.2)
                case .dot:
                    ctx.fill(Path(ellipseIn: CGRect(x: point.x - max(s, 1.5), y: point.y - max(s, 1.5), width: 2 * max(s, 1.5), height: 2 * max(s, 1.5))), with: ink)
                case .circle:
                    ctx.stroke(Path(ellipseIn: CGRect(x: point.x - s, y: point.y - s, width: 2 * s, height: 2 * s)), with: ink, lineWidth: 1)
                }
            }
            for m in reticle.windageMarks where m.value > 0 && m.value < side {
                draw(m, at: p(m.value, 0), horizontal: false)
                draw(m, at: p(-m.value, 0), horizontal: false)
            }
            for m in reticle.elevationMarks where m.value > 0 && m.value < bottom {
                draw(m, at: p(0, m.value), horizontal: true)
            }

            // Hold point.
            let hold = p(max(min(windage, field - 1), -(field - 1)), min(elevation, field - 1))
            let dot = CGRect(x: hold.x - 5, y: hold.y - 5, width: 10, height: 10)
            ctx.fill(Path(ellipseIn: dot), with: .color(Brand.accent))
            ctx.stroke(Path(ellipseIn: dot.insetBy(dx: -3, dy: -3)), with: .color(Brand.accent.opacity(0.5)), lineWidth: 1.5)
        }
        .accessibilityLabel("Reticle hold diagram")
    }
}
