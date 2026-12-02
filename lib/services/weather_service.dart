import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/weather.dart';

class WeatherFailure implements Exception {
  final String message;
  const WeatherFailure(this.message);

  @override
  String toString() => message;
}

/// Open-Meteo: free weather API, no key needed. https://open-meteo.com
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<WeatherReport> fetch({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current':
      'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m,is_day',
      'daily':
      'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
      'timezone': 'auto',
      'forecast_days': '5',
    });

    try {
      final response = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        debugPrint('WeatherService: HTTP ${response.statusCode}');
        throw const WeatherFailure(
            'The weather service is not available right now.');
      }
      return WeatherReport.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    } on WeatherFailure {
      rethrow;
    } on TimeoutException {
      throw const WeatherFailure('The weather service took too long to answer.');
    } on SocketException {
      throw const WeatherFailure('No internet connection.');
    } on http.ClientException {
      throw const WeatherFailure('No internet connection.');
    } catch (e, st) {
      // Unexpected JSON shape, parsing errors...
      debugPrint('WeatherService: $e\n$st');
      throw const WeatherFailure('The weather data could not be read.');
    }
  }
}