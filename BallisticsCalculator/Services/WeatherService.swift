import Foundation

struct WeatherSnapshot: Equatable, Sendable {
    var temperatureF: Double
    var humidityPercent: Double
    var stationPressureInHg: Double
    var windSpeedMph: Double
    var windGustMph: Double
    var windFromDeg: Double
    var elevationFt: Double?
    var fetchedAt: Date
}

/// Current conditions from Open-Meteo (free, no API key).
enum WeatherService {
    enum WeatherError: LocalizedError {
        case badResponse
        var errorDescription: String? { "Weather service returned an unexpected response." }
    }

    private struct Response: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let relative_humidity_2m: Double
            let surface_pressure: Double
            let wind_speed_10m: Double
            let wind_direction_10m: Double
            let wind_gusts_10m: Double?
        }
        let current: Current
        let elevation: Double?
    }

    static func fetch(latitude: Double, longitude: Double) async throws -> WeatherSnapshot {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.4f", latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.4f", longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,relative_humidity_2m,surface_pressure,wind_speed_10m,wind_direction_10m,wind_gusts_10m"),
            URLQueryItem(name: "temperature_unit", value: "fahrenheit"),
            URLQueryItem(name: "wind_speed_unit", value: "mph"),
        ]

        let (data, response) = try await URLSession.shared.data(from: components.url!)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw WeatherError.badResponse }
        let decoded = try JSONDecoder().decode(Response.self, from: data)
        let c = decoded.current

        return WeatherSnapshot(
            temperatureF: c.temperature_2m,
            humidityPercent: c.relative_humidity_2m,
            stationPressureInHg: c.surface_pressure / 33.8639,   // hPa → inHg
            windSpeedMph: c.wind_speed_10m,
            windGustMph: c.wind_gusts_10m ?? c.wind_speed_10m,
            windFromDeg: c.wind_direction_10m,
            elevationFt: decoded.elevation.map { $0 * 3.28084 },
            fetchedAt: Date()
        )
    }
}
