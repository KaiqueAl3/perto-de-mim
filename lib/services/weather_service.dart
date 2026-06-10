import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/weather_info.dart';

/// Open-Meteo — clima gratuito, sem chave de API.
class WeatherService {
  static const _timeout = Duration(seconds: 15);

  Future<WeatherInfo> fetch({
    required double lat,
    required double lon,
  }) async {
    final uri = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=$lat&longitude=$lon'
      '&current=temperature_2m,weather_code,wind_speed_10m'
      '&hourly=temperature_2m,weather_code,precipitation_probability'
      '&forecast_days=1&timezone=auto',
    );

    final response = await http.get(uri).timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('Open-Meteo retornou ${response.statusCode}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final current = data['current'] as Map<String, dynamic>;
    final hourly = data['hourly'] as Map<String, dynamic>;

    final times = (hourly['time'] as List<dynamic>);
    final temps = (hourly['temperature_2m'] as List<dynamic>);
    final codes = (hourly['weather_code'] as List<dynamic>);
    final precs = (hourly['precipitation_probability'] as List<dynamic>?) ?? [];

    final now = DateTime.now();
    final forecasts = <HourForecast>[];
    for (var i = 0; i < times.length; i++) {
      final t = DateTime.tryParse(times[i] as String);
      if (t == null || t.isBefore(now.subtract(const Duration(hours: 1)))) {
        continue;
      }
      forecasts.add(HourForecast(
        time: t,
        temperature: (temps[i] as num).toDouble(),
        weatherCode: (codes[i] as num).toInt(),
        precipitationProbability:
            i < precs.length ? (precs[i] as num).toInt() : 0,
      ));
      if (forecasts.length >= 12) break;
    }

    return WeatherInfo(
      temperature: (current['temperature_2m'] as num).toDouble(),
      weatherCode: (current['weather_code'] as num).toInt(),
      windSpeed: (current['wind_speed_10m'] as num).toDouble(),
      hourly: forecasts,
    );
  }
}
