import 'dart:convert';
import 'dart:io';

/// Live location through NavIQ's Supabase functions. Only the holder of the
/// secret can move or stop a share; anyone with the link can watch it.
const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_KEY');
const liveShareEnabled = _url != '' && _key != '';
const viewerUrl = 'https://naviq-live.vercel.app/';

String liveLink(String id) => '$viewerUrl?id=$id';

class LiveShare {
  const LiveShare(this.id, this.secret);
  final String id, secret;
  String get link => liveLink(id);
}

LiveShare parseShare(String body) {
  final decoded = jsonDecode(body);
  final row = (decoded is List ? decoded.first : decoded) as Map;
  return LiveShare(row['id'] as String, row['secret'] as String);
}

Future<String> _rpc(String name, Map<String, Object> args) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final request =
        await client.postUrl(Uri.parse('$_url/rest/v1/rpc/$name'));
    request.headers.set('apikey', _key);
    request.headers.contentType = ContentType.json;
    request.write(jsonEncode(args));
    final response =
        await request.close().timeout(const Duration(seconds: 10));
    final text = await response.transform(utf8.decoder).join();
    if (response.statusCode >= 300) {
      throw HttpException('HTTP ${response.statusCode}');
    }
    return text;
  } finally {
    client.close();
  }
}

Future<LiveShare> startShare({int hours = 8}) async =>
    parseShare(await _rpc('start_share', {'hours': hours}));

/// False once the share has expired or been stopped.
Future<bool> updateShare(LiveShare s, double lat, double lon) async =>
    await _rpc('update_share', {
      'share': s.id,
      'key': s.secret,
      'new_lat': lat,
      'new_lon': lon,
    }) ==
    'true';

Future<void> stopShare(LiveShare s) =>
    _rpc('stop_share', {'share': s.id, 'key': s.secret});
