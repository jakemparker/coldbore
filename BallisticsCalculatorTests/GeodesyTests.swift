import Testing
@testable import BallisticsCalculator

struct GeodesyTests {
    private let start = GeoPoint(latitude: 33.75, longitude: -84.39)

    @Test func dueNorthMovesLatitudeOnly() {
        let p = Geodesy.destination(from: start, bearingDeg: 0, distanceM: 1000)
        #expect(abs(p.longitude - start.longitude) < 1e-9)
        // 1 km ≈ 0.008993° of latitude.
        #expect(abs((p.latitude - start.latitude) - 0.008993) < 0.00001)
    }

    @Test func roundTripsDistanceAndBearing() {
        for bearing in [0.0, 45, 90, 180, 271, 342] {
            let d = 400 * Geodesy.metersPerYard
            let p = Geodesy.destination(from: start, bearingDeg: bearing, distanceM: d)
            #expect(abs(Geodesy.distance(from: start, to: p) - d) < 0.01)
            let back = Geodesy.bearing(from: start, to: p)
            let diff = abs((back - bearing + 540).truncatingRemainder(dividingBy: 360) - 180)
            #expect(diff < 0.01)
        }
    }

    @Test func wrapsAcrossTheDateLine() {
        let p = Geodesy.destination(from: GeoPoint(latitude: 0, longitude: 179.9999), bearingDeg: 90, distanceM: 1000)
        #expect(p.longitude < -179.99)
    }

    @Test func uphillShotLandsCloserOnTheMap() {
        #expect(abs(Geodesy.horizontalDistance(lineOfSight: 400, lookAngleDeg: 20) - 375.88) < 0.01)
        #expect(Geodesy.horizontalDistance(lineOfSight: 400, lookAngleDeg: 0) == 400)
    }

    @Test func searchRadiusGrowsWithCompassError() {
        let d = 400 * Geodesy.metersPerYard
        let tight = Geodesy.searchRadius(distanceM: d, headingAccuracyDeg: 2, gpsAccuracyM: 5)
        let loose = Geodesy.searchRadius(distanceM: d, headingAccuracyDeg: 10, gpsAccuracyM: 5)
        #expect(tight < loose)
        #expect((13...14).contains(tight))   // √(12.8² + 5²)
        #expect(Geodesy.searchRadius(distanceM: 10, headingAccuracyDeg: 0, gpsAccuracyM: 0) == 5)
    }
}
