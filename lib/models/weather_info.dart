import 'package:flutter/material.dart';

class HourForecast {
  final DateTime time;
  final double temperature;
  final int weatherCode;
  final int precipitationProbability;

  const HourForecast({
    required this.time,
    required this.temperature,
    required this.weatherCode,
    required this.precipitationProbability,
  });
}

class WeatherInfo {
  final double temperature;
  final int weatherCode;
  final double windSpeed;
  final List<HourForecast> hourly;

  const WeatherInfo({
    required this.temperature,
    required this.weatherCode,
    required this.windSpeed,
    required this.hourly,
  });

  String get description => weatherDescription(weatherCode);
  IconData get icon => weatherIcon(weatherCode);

  /// true se há boa chance de chuva nas próximas horas.
  bool get rainSoon =>
      hourly.take(6).any((h) => h.precipitationProbability >= 50);

  bool get extremeHeat => temperature >= 33;
  bool get cold => temperature <= 12;

  /// Alerta amigável baseado nas condições.
  String? get advisory {
    if (rainSoon) return 'Possibilidade de chuva — leve um guarda-chuva. ☔';
    if (extremeHeat) {
      return 'Calor forte — hidrate-se e use protetor solar. 🥵';
    }
    if (cold) return 'Está frio — leve um agasalho. 🧥';
    return null;
  }
}

/// Mapeia o código WMO do Open-Meteo para descrição em PT-BR.
String weatherDescription(int code) {
  if (code == 0) return 'Céu limpo';
  if (code <= 2) return 'Parcialmente nublado';
  if (code == 3) return 'Nublado';
  if (code <= 48) return 'Névoa';
  if (code <= 57) return 'Garoa';
  if (code <= 67) return 'Chuva';
  if (code <= 77) return 'Neve';
  if (code <= 82) return 'Pancadas de chuva';
  if (code <= 86) return 'Pancadas de neve';
  return 'Tempestade';
}

IconData weatherIcon(int code) {
  if (code == 0) return Icons.wb_sunny;
  if (code <= 2) return Icons.wb_cloudy;
  if (code == 3) return Icons.cloud;
  if (code <= 48) return Icons.foggy;
  if (code <= 67) return Icons.water_drop;
  if (code <= 77) return Icons.ac_unit;
  if (code <= 86) return Icons.grain;
  return Icons.thunderstorm;
}
