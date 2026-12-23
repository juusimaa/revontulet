import Foundation

/// FMI's local magnetic activity value R, computed from 10-second magnetometer averages
/// (research.md R1).
public enum RIndex {
    /// 1350 / (3 components × 10 s): converts the mean summed difference to FMI's R scale.
    static let scale = 45.0
    /// Approximates FMI's instrument noise floor; fitted against FMI's published values.
    static let offset = 1.5
    static let sampleInterval = 10
    /// Number of differences in the window (10 minutes of 10 s samples).
    static let differenceCount = 60
    /// The newest half of the differences weighs twice as much as the older half.
    static let newestWeight = 2.0
    static let maxMissingSamples = 3
    /// nT summed over X, Y and Z. The largest real jump away and back in the recorded nights is
    /// 11.5; a glitch under 20 lifts R by less than 40, below every station's threshold (research R1).
    static let glitchJump = 20.0

    /// R for the 10 minutes ending at `end`.
    ///
    /// FMI labels R with the end of the last 10 s averaging interval, so the window holds the 61
    /// samples at `end − 610 s … end − 10 s`. Samples outside the window only help to tell glitches
    /// inside it. Returns nil when more than 3 samples in the window are missing (absent or with a
    /// missing component).
    public static func compute(samples: [MagnetometerSample], end: Date) -> Double? {
        let endSecond = Int(end.timeIntervalSince1970.rounded())
        let fields = fields(samples)

        // The newest sample comes first.
        let seconds = (1...differenceCount + 1).map { endSecond - $0 * sampleInterval }
        guard seconds.count(where: { fields[$0] == nil }) <= maxMissingSamples else { return nil }
        // Glitches are left out but do not count as missing, so a few of them never hide R.
        let window = seconds.map { isGlitch(at: $0, in: fields) ? nil : fields[$0] }

        var weightedSum = 0.0
        var weightSum = 0.0
        for k in 0..<differenceCount {
            guard let newer = window[k], let older = window[k + 1] else { continue }
            let weight = k < differenceCount / 2 ? newestWeight : 1
            weightedSum += weight * change(newer, older)
            weightSum += weight
        }
        guard weightSum > 0 else { return nil }
        return max(0, scale * weightedSum / weightSum - offset)
    }

    typealias Field = (x: Double, y: Double, z: Double)

    /// The complete samples by their time in seconds.
    static func fields(_ samples: [MagnetometerSample]) -> [Int: Field] {
        var fields: [Int: Field] = [:]
        for sample in samples {
            guard let x = sample.x, let y = sample.y, let z = sample.z else { continue }
            fields[Int(sample.time.timeIntervalSince1970.rounded())] = (x, y, z)
        }
        return fields
    }

    /// Whether the sample is one of the single bad values FMI's data sometimes has: far from both
    /// neighbours, which agree with each other. With only one neighbour (the newest sample, or
    /// beside a gap) a jump does not count until the next sample confirms it.
    static func isGlitch(at second: Int, in fields: [Int: Field]) -> Bool {
        guard let sample = fields[second] else { return false }
        let newer = fields[second + sampleInterval], older = fields[second - sampleInterval]
        let jump = [newer, older].compactMap { $0.map { change($0, sample) } }.min() ?? 0
        guard jump >= glitchJump else { return false }
        guard let newer, let older else { return true }
        return change(newer, older) <= jump / 2
    }

    private static func change(_ a: Field, _ b: Field) -> Double {
        abs(a.x - b.x) + abs(a.y - b.y) + abs(a.z - b.z)
    }
}
