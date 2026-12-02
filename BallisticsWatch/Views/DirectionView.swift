import SwiftUI

/// Compass page: lock the line of fire and see how the wind hits it.
struct DirectionView: View {
    @Environment(WatchSession.self) private var session
    @State private var crownBearing: Double = 0

    var body: some View {
        let c = session.conditions
        let rel = c.windFromRelativeDeg
        let manual = session.directionLocked || !session.headingAvailable || session.heading == nil
        // A Crown-set bearing is taken as true; otherwise use what the compass gave.
        let fromCompass = !session.manualBearingSet && (session.directionLocked || session.heading != nil)
        let isTrue = !fromCompass || (session.directionLocked ? session.lockedBearingIsTrue : session.headingIsTrue)
        let accuracy = fromCompass ? (session.directionLocked ? session.lockedHeadingAccuracyDeg : session.headingAccuracyDeg) : nil

        VStack(spacing: 4) {
            HStack(spacing: 8) {
                MiniRose(azimuth: c.shotAzimuthDeg, windRel: rel, windSpeed: c.windSpeedMph)
                    .frame(width: 78, height: 78)
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(Int(c.shotAzimuthDeg.rounded()) % 360)°")
                        .font(.system(size: 26, weight: .bold, design: .rounded).monospacedDigit())
                    Text("\(c.shotAzimuthDeg.compassPoint) · \(isTrue ? "True" : "Mag")")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(isTrue ? Color.secondary : Color.orange)
                    Text(session.directionLocked ? "Locked" : (session.heading != nil ? "Live" : "Manual"))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(session.directionLocked ? .orange : (session.heading != nil ? .green : .secondary))
                }
                Spacer(minLength: 0)
            }
            Text("Wind \(c.windSpeedMph.formatted(.number.precision(.fractionLength(0)))) mph from \(rel.clockPosition)")
                .font(.system(size: 13, weight: .semibold))
            if CompassMath.isPoor(accuracyDeg: accuracy), let accuracy {
                Text("±\(Int(accuracy.rounded()))° · move away from metal, recalibrate")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            } else if fromCompass && !isTrue {
                Text("Magnetic until GPS fixes")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            if session.headingAvailable && session.heading != nil {
                Button(session.directionLocked ? "Unlock" : "Lock to target") {
                    session.directionLocked ? session.unlockDirection() : session.lockDirection()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            } else {
                Text("Crown sets bearing").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 4)
        .focusable(manual)
        .digitalCrownRotation($crownBearing, from: 0, through: 359, by: 1, sensitivity: .medium,
                               isContinuous: true, isHapticFeedbackEnabled: true)
        .onChange(of: crownBearing) { _, v in
            let delta = (v - session.conditions.shotAzimuthDeg).normalizedDegrees
            // onAppear seeds the Crown with the rounded bearing; only a real turn counts as a manual bearing.
            guard manual, min(delta, 360 - delta) > 0.5 else { return }
            session.conditions.shotAzimuthDeg = v.normalizedDegrees
            session.manualBearingSet = true
        }
        .onAppear { crownBearing = c.shotAzimuthDeg.rounded() }
    }
}

/// Small compass rose: line of fire points up, wind arrow points in from where it blows.
struct MiniRose: View {
    let azimuth: Double
    let windRel: Double
    let windSpeed: Double

    var body: some View {
        Canvas { ctx, size in
            let r = min(size.width, size.height) / 2
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r + 1, y: c.y - r + 1, width: 2 * r - 2, height: 2 * r - 2)),
                       with: .color(.gray.opacity(0.6)), lineWidth: 1.5)
            // North marker rotates with the world.
            let n = -azimuth * .pi / 180
            let np = CGPoint(x: c.x + sin(n) * (r - 7), y: c.y - cos(n) * (r - 7))
            ctx.draw(Text("N").font(.system(size: 9, weight: .heavy)).foregroundColor(.red), at: np)
            // Line of fire.
            var shot = Path()
            shot.move(to: c); shot.addLine(to: CGPoint(x: c.x, y: c.y - r * 0.5))
            ctx.stroke(shot, with: .color(.orange), lineWidth: 2.5)
            var head = Path()
            head.move(to: CGPoint(x: c.x - 5, y: c.y - r * 0.4))
            head.addLine(to: CGPoint(x: c.x, y: c.y - r * 0.6))
            head.addLine(to: CGPoint(x: c.x + 5, y: c.y - r * 0.4))
            head.closeSubpath()
            ctx.fill(head, with: .color(.orange))
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 3, y: c.y - 3, width: 6, height: 6)), with: .color(.orange))
            // Wind arrow from the rim toward the center.
            if windSpeed > 0.1 {
                let a = windRel * .pi / 180
                let from = CGPoint(x: c.x + sin(a) * (r - 4), y: c.y - cos(a) * (r - 4))
                let to = CGPoint(x: c.x + sin(a) * r * 0.32, y: c.y - cos(a) * r * 0.32)
                var w = Path(); w.move(to: from); w.addLine(to: to)
                ctx.stroke(w, with: .color(.cyan), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                let back = a + .pi
                for side in [-0.5, 0.5] {
                    var tip = Path()
                    tip.move(to: to)
                    tip.addLine(to: CGPoint(x: to.x + sin(back + side) * 7, y: to.y - cos(back + side) * 7))
                    ctx.stroke(tip, with: .color(.cyan), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                }
            }
        }
    }
}
