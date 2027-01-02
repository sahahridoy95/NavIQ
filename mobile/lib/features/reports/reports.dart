import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

/// Crowd reports in the free NavIQ Supabase project. The publishable key is
/// public by design; row level security limits what it can do.
const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_KEY');
const reportsEnabled = _url != '' && _key != '';

/// Kind to icon, colour, Bangla and English name.
const reportKinds = <String, (IconData, Color, String, String)>{
  'accident': (Icons.car_crash, Color(0xFFE5484D), 'দুর্ঘটনা', 'Accident'),
  'jam': (Icons.traffic, Color(0xFFF76B15), 'জ্যাম', 'Traffic jam'),
  'closed': (Icons.block, Color(0xFF8E4EC6), 'রাস্তা বন্ধ', 'Road closed'),
  'flood': (Icons.flood, Color(0xFF0090FF), 'জলাবদ্ধতা', 'Flooding'),
  'hazard': (Icons.warning, Color(0xFFD9A400), 'বিপদ', 'Hazard'),
};

class Report {
  const Report(this.id, this.kind, this.lat, this.lon);
  final int id;
  final String kind;
  final double lat, lon;
}

List<Report> parseReports(String body) => [
      for (final e in (jsonDecode(body) as List).cast<Map<String, dynamic>>())
        if (reportKinds.containsKey(e['kind']))
          Report(e['id'] as int, e['kind'] as String,
              (e['lat'] as num).toDouble(), (e['lon'] as num).toDouble())
    ];

Uri reportsUri(
        String base, double south, double west, double north, double east) =>
    Uri.parse('$base/rest/v1/reports?select=id,kind,lat,lon'
        '&lat=gte.$south&lat=lte.$north&lon=gte.$west&lon=lte.$east'
        '&order=created_at.desc&limit=100');

Future<String> _send(String method, Uri uri, [Object? body]) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final request = await client.openUrl(method, uri);
    request.headers.set('apikey', _key);
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.headers.set('Prefer', 'return=minimal');
      request.write(jsonEncode(body));
    }
    final response =
        await request.close().timeout(const Duration(seconds: 15));
    final text = await response.transform(utf8.decoder).join();
    if (response.statusCode >= 300) {
      throw HttpException('HTTP ${response.statusCode}', uri: uri);
    }
    return text;
  } finally {
    client.close();
  }
}

Future<List<Report>> fetchReports(
        double south, double west, double north, double east) async =>
    parseReports(
        await _send('GET', reportsUri(_url, south, west, north, east)));

Future<void> sendReport(String kind, double lat, double lon) => _send('POST',
    Uri.parse('$_url/rest/v1/reports'), {'kind': kind, 'lat': lat, 'lon': lon});

/// Five big round buttons; returns the picked kind.
class ReportSheet extends StatelessWidget {
  const ReportSheet({super.key, required this.bn});

  final bool bn;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final MapEntry(:key, :value) in reportKinds.entries)
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.pop(context, key),
                  child: SizedBox(
                    width: 92,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      CircleAvatar(
                          radius: 28,
                          backgroundColor: value.$2,
                          child:
                              Icon(value.$1, color: Colors.white, size: 30)),
                      const SizedBox(height: 4),
                      Text(bn ? value.$3 : value.$4,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelSmall),
                    ]),
                  ),
                ),
            ],
          ),
        ),
      );
}
