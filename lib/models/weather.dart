import 'package:flutter/material.dart';

/// Description and icon for a WMO weather code (used by Open-Meteo).
class WeatherCondition {
  const WeatherCondition(this.label, this.icon);

  final String label;
  final IconData icon;

  static WeatherCondition fromCode(int code, {bool isDay = true}) {
    if (code == 0) {
      return isDay
          ? const WeatherCondition('Clear sky', Icons.wb_sunny_rounded)
          : const WeatherCondition('Clear night', Icons.nightlight_round);
    }
    if (code == 1 || code == 2) {
      return const WeatherCondition('Partly cloudy', Icons.wb_cloudy_rounded);
    }
    if (code == 3) {
      return const WeatherCondition('Overcast', Icons.cloud_rounded);
    }
    if (code == 45 || code == 48) {
      return const WeatherCondition('Fog', Icons.foggy);
    }
    if (code >= 51 && code <= 57) {
      return const WeatherCondition('Drizzle', Icons.grain);
    }
    if (code >= 61 && code <= 67) {
      return const WeatherCondition('Rain', Icons.water_drop_rounded);
    }
    if (code >= 71 && code <= 77) {
      return const WeatherCondition('Snow', Icons.ac_unit_rounded);
    }
    if (code >= 80 && code <= 82) {
      return const WeatherCondition('Rain showers', Icons.water_drop_rounded);
    }
    if (code == 85 || code == 86) {
      return const WeatherCondition('Snow showers', Icons.ac_unit_rounded);
    }
    if (code >= 95) {
      return const WeatherCondition('Thunderstorm', Icons.thunderstorm_rounded);
    }
    return const WeatherCondition('Unknown', Icons.help_outline_rounded);
  }
}

class CurrentWeather {
  const CurrentWeather({
    required this.temperature,
    required this.apparentTemperature,
    required this.humidity,
    required this.windSpeed,
    required this.code,
    required this.isDay,
  });

  final double temperature; // °C
  final double apparentTemperature; // °C
  final int humidity; // %
  final double windSpeed; // km/h
  final int code;
  final bool isDay;

  WeatherCondition get condition =>
      WeatherCondition.fromCode(code, isDay: isDay);

  factory CurrentWeather.fromJson(Map<String, dynamic> json) => CurrentWeather(
    temperature: (json['temperature_2m'] as num).toDouble(),
    apparentTemperature: (json['apparent_temperature'] as num).toDouble(),
    humidity: (json['relative_humidity_2m'] as num).round(),
    windSpeed: (json['wind_speed_10m'] as num).toDouble(),
    code: (json['weather_code'] as num).toInt(),
    isDay: (json['is_day'] as num?) == 1,
  );
}

class DailyForecast {
  const DailyForecast({
    required this.date,
    required this.code,
    required this.max,
    required this.min,
    this.precipitationChance,
  });

  final DateTime date;
  final int code;
  final double max; // °C
  final double min; // °C
  final int? precipitationChance; // %

  WeatherCondition get condition => WeatherCondition.fromCode(code);
}

class WeatherReport {
  const WeatherReport({required this.current, required this.daily});

  final CurrentWeather current;
  final List<DailyForecast> daily;

  factory WeatherReport.fromJson(Map<String, dynamic> json) {
    final current =
    CurrentWeather.fromJson(json['current'] as Map<String, dynamic>);

    final d = (json['daily'] as Map<String, dynamic>?) ?? const {};
    final times = (d['time'] as List?) ?? const [];
    List<num?> column(String key) =>
        (d[key] as List?)?.cast<num?>() ?? const <num?>[];
    final codes = column('weather_code');
    final maxes = column('temperature_2m_max');
    final mins = column('temperature_2m_min');
    final rain = column('precipitation_probability_max');

    final daily = <DailyForecast>[];
    for (var i = 0; i < times.length; i++) {
      final max = i < maxes.length ? maxes[i] : null;
      final min = i < mins.length ? mins[i] : null;
      if (max == null || min == null) continue; // incomplete day: skip it
      daily.add(DailyForecast(
        date: DateTime.parse(times[i] as String),
        code: (i < codes.length ? codes[i] : null)?.toInt() ?? 0,
        max: max.toDouble(),
        min: min.toDouble(),
        precipitationChance: (i < rain.length ? rain[i] : null)?.round(),
      ));
    }
    return WeatherReport(current: current, daily: daily);
  }
}