import Foundation

/// Turns raw Digital Crown movement into range changes with acceleration:
/// slow, deliberate turns move 1 yard per crown unit; faster spins multiply
/// the change (and snap to round numbers) so long distances take one flick.
nonisolated struct CrownAccelerator: Sendable {
    /// Crown units per second below which movement is 1:1.
    var precisionSpeed = 6.0
    /// Largest multiplier for very fast spins.
    var maxGain = 25.0

    private(set) var value: Double
    private var lastRaw: Double?
    private var lastTime: Double?
    private var speed = 0.0          // smoothed units/sec

    init(value: Double) { self.value = value }

    /// Multiplier for a given crown speed (units/sec).
    func gain(forSpeed s: Double) -> Double {
        guard s > precisionSpeed else { return 1 }
        return min(1 + pow((s - precisionSpeed) / 10, 1.5), maxGain)
    }

    /// Snap size for the current speed: 1 yd slow, 5 yd medium, 25 yd fast.
    func snap(forGain g: Double) -> Double {
        g >= 10 ? 25 : g >= 3 ? 5 : 1
    }

    mutating func reset(to v: Double) {
        value = v
        lastRaw = nil
        lastTime = nil
        speed = 0
    }

    /// Feed the crown's raw (continuous, wrapping) position. Returns the new value.
    @discardableResult
    mutating func update(raw: Double, time: Double, wrapSpan: Double, range: ClosedRange<Double>) -> Double {
        defer { lastRaw = raw; lastTime = time }
        guard let lastRaw, let lastTime else { return value }
        var delta = raw - lastRaw
        // Continuous crown wraps at the ends of its span.
        if delta > wrapSpan / 2 { delta -= wrapSpan } else if delta < -wrapSpan / 2 { delta += wrapSpan }
        let dt = max(time - lastTime, 0.008)
        let instant = abs(delta) / dt
        // Rise quickly, fall a bit slower so a flick keeps its momentum.
        speed = instant > speed ? speed + 0.6 * (instant - speed) : speed + 0.3 * (instant - speed)
        let g = gain(forSpeed: speed)
        var next = value + delta * g
        let step = snap(forGain: g)
        if step > 1 { next = (next / step).rounded() * step }
        value = min(max(next, range.lowerBound), range.upperBound)
        return value
    }
}
