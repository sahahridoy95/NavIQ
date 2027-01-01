import 'dart:convert';
import 'dart:io';

/// HTTPS text request with our User-Agent, as the free services require.
Future<String> httpText(Uri uri, {String? form}) async {
  final client = HttpClient()
    ..userAgent = 'NavIQ/0.3 (https://github.com/sahahridoy95/NavIQ)'
    ..connectionTimeout = const Duration(seconds: 10);
  try {
    final request = await client.openUrl(form == null ? 'GET' : 'POST', uri);
    if (form != null) {
      request.headers.contentType =
          ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');
      request.write(form);
    }
    final response =
        await request.close().timeout(const Duration(seconds: 25));
    if (response.statusCode != 200) {
      throw HttpException('HTTP ${response.statusCode}', uri: uri);
    }
    return await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 25));
  } finally {
    client.close();
  }
}
