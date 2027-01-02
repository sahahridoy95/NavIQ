import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/http.dart';

const styleUrl = 'https://tiles.openfreemap.org/styles/liberty';

/// The map engine cannot shape Bangla script (letters come out broken), so
/// every name label is switched to the English / Latin form.
String latinLabels(String body) {
  final style = jsonDecode(body) as Map<String, dynamic>;
  for (final layer in (style['layers'] as List).cast<Map<String, dynamic>>()) {
    final layout = layer['layout'] as Map<String, dynamic>?;
    final field = layout?['text-field'];
    if (field == null || !jsonEncode(field).contains('name')) continue;
    layout!['text-field'] = [
      'coalesce',
      ['get', 'name_en'],
      ['get', 'name:latin'],
      ['get', 'name'],
    ];
  }
  return jsonEncode(style);
}

Future<File> _file() async => File(
    '${(await getApplicationSupportDirectory()).path}/style_latin.json');

Future<String> _fetch() async {
  final style = latinLabels(await httpText(Uri.parse(styleUrl)));
  await (await _file()).writeAsString(style);
  return style;
}

/// Saved copy first (instant and offline); refreshed for the next start.
Future<String> loadMapStyle() async {
  try {
    final file = await _file();
    if (await file.exists()) {
      final saved = await file.readAsString();
      jsonDecode(saved);
      _fetch().then((_) {}, onError: (_) {});
      return saved;
    }
    return await _fetch().timeout(const Duration(seconds: 6));
  } catch (_) {
    return styleUrl;
  }
}
