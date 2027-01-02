import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/http.dart';
import '../../core/strings.dart';
import '../route/route_service.dart';

/// Open-Meteo forecast (free for non-commercial use).
class Forecast {
  const Forecast(this.now, this.feels, this.humidity, this.wind, this.hours,
      this.days);
  final Weather now;
  final double feels, wind;
  final int humidity;
  final List<({DateTime at, double temp, int code, int rain})> hours;
  final List<({DateTime day, double max, double min, int code, int rain})> days;
}

Forecast parseForecast(String body) {
  final j = jsonDecode(body) as Map;
  final c = j['current'] as Map;
  final h = j['hourly'] as Map;
  final d = j['daily'] as Map;
  double n(Object? v) => (v as num?)?.toDouble() ?? 0;
  int i(Object? v) => (v as num?)?.toInt() ?? 0;
  final from = DateTime.parse(c['time'] as String);
  final hours = <({DateTime at, double temp, int code, int rain})>[];
  final times = (h['time'] as List).cast<String>();
  for (var k = 0; k < times.length && hours.length < 24; k++) {
    final at = DateTime.parse(times[k]);
    if (at.isBefore(from)) continue;
    hours.add((
      at: at,
      temp: n(h['temperature_2m'][k]),
      code: i(h['weather_code'][k]),
      rain: i(h['precipitation_probability'][k]),
    ));
  }
  final dates = (d['time'] as List).cast<String>();
  return Forecast(
    Weather(n(c['temperature_2m']), i(c['weather_code'])),
    n(c['apparent_temperature']),
    n(c['wind_speed_10m']),
    i(c['relative_humidity_2m']),
    hours,
    [
      for (var k = 0; k < dates.length; k++)
        (
          day: DateTime.parse(dates[k]),
          max: n(d['temperature_2m_max'][k]),
          min: n(d['temperature_2m_min'][k]),
          code: i(d['weather_code'][k]),
          rain: i(d['precipitation_probability_max'][k]),
        )
    ],
  );
}

Future<Forecast> fetchForecast(double lat, double lon) async => parseForecast(
    await httpText(Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '$lat',
      'longitude': '$lon',
      'timezone': 'auto',
      'current': 'temperature_2m,weather_code,apparent_temperature,'
          'relative_humidity_2m,wind_speed_10m',
      'hourly': 'temperature_2m,weather_code,precipitation_probability',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,'
          'precipitation_probability_max',
      'forecast_days': '7',
    })));

(IconData, Color) weatherStyle(int code) => switch (weatherKind(code)) {
      'clear' => (Icons.wb_sunny, const Color(0xFFF5A623)),
      'cloud' => (Icons.cloud, const Color(0xFF7C8DA6)),
      'fog' => (Icons.foggy, const Color(0xFF9AA5B1)),
      'storm' => (Icons.thunderstorm, const Color(0xFF6A5AE0)),
      'snow' => (Icons.ac_unit, const Color(0xFF4CC3FF)),
      _ => (Icons.water_drop, const Color(0xFF0090FF)),
    };

const _weekdays = [
  ('সোম', 'Mon'),
  ('মঙ্গল', 'Tue'),
  ('বুধ', 'Wed'),
  ('বৃহঃ', 'Thu'),
  ('শুক্র', 'Fri'),
  ('শনি', 'Sat'),
  ('রবি', 'Sun'),
];

class WeatherSheet extends StatefulWidget {
  const WeatherSheet(
      {super.key, required this.strings, required this.lat, required this.lon});

  final Strings strings;
  final double lat, lon;

  @override
  State<WeatherSheet> createState() => _WeatherSheetState();
}

class _WeatherSheetState extends State<WeatherSheet>
    with SingleTickerProviderStateMixin {
  late final _bob = AnimationController(
      vsync: this, duration: const Duration(seconds: 2))
    ..repeat(reverse: true);
  late final _forecast = fetchForecast(widget.lat, widget.lon);

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.6,
          child: FutureBuilder<Forecast>(
            future: _forecast,
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(child: Text(widget.strings.networkError));
              }
              final f = snap.data;
              if (f == null) {
                return const Center(child: CircularProgressIndicator());
              }
              return _body(context, f);
            },
          ),
        ),
      );

  Widget _body(BuildContext context, Forecast f) {
    final text = Theme.of(context).textTheme;
    final bn = widget.strings.bn;
    final (icon, color) = weatherStyle(f.now.code);
    String deg(double v) => '${v.round()}°';
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          SlideTransition(
            position: Tween(
                    begin: const Offset(0, -0.08), end: const Offset(0, 0.08))
                .animate(CurvedAnimation(parent: _bob, curve: Curves.easeInOut)),
            child: Icon(icon, size: 72, color: color),
          ),
          const SizedBox(width: 16),
          Text(deg(f.now.celsius), style: text.displayMedium),
        ]),
        Text(widget.strings.weather(weatherKind(f.now.code)),
            textAlign: TextAlign.center, style: text.titleMedium),
        const SizedBox(height: 8),
        Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
          Chip(
              avatar: const Icon(Icons.thermostat, size: 18),
              label: Text(deg(f.feels))),
          Chip(
              avatar: const Icon(Icons.water_drop, size: 18),
              label: Text('${f.humidity}%')),
          Chip(
              avatar: const Icon(Icons.air, size: 18),
              label: Text('${f.wind.round()} ${widget.strings.kmh}')),
        ]),
        SizedBox(
          height: 96,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final h in f.hours)
              SizedBox(
                width: 54,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${h.at.hour}:00', style: text.labelSmall),
                  Icon(weatherStyle(h.code).$1, color: weatherStyle(h.code).$2),
                  Text(deg(h.temp)),
                  Text('${h.rain}%', style: text.labelSmall),
                ]),
              ),
          ]),
        ),
        const Divider(),
        for (final d in f.days)
          Row(children: [
            SizedBox(
                width: 56,
                child: Text(bn
                    ? _weekdays[d.day.weekday - 1].$1
                    : _weekdays[d.day.weekday - 1].$2)),
            Icon(weatherStyle(d.code).$1, color: weatherStyle(d.code).$2),
            const SizedBox(width: 12),
            Text('☂ ${d.rain}%', style: text.labelMedium),
            const Spacer(),
            Text('${deg(d.max)} / ${deg(d.min)}'),
          ]),
        const SizedBox(height: 8),
        Text('Open-Meteo.com', style: text.labelSmall),
      ],
    );
  }
}
