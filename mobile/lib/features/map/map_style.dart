import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/http.dart';
import 'satellite_style.dart';

const styleUrl = 'https://tiles.openfreemap.org/styles/liberty';

/// Readable labels (the engine cannot shape Bangla script) plus hill shading.
String prepareStyle(String body) {
  final style = jsonDecode(body) as Map<String, dynamic>;
  final layers = (style['layers'] as List).cast<Map<String, dynamic>>();
  for (final layer in layers) {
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
  (style['sources'] as Map<String, dynamic>)['terrain'] = {
    'type': 'raster-dem',
    'tiles': [
      'https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png'
    ],
    'encoding': 'terrarium',
    'tileSize': 256,
    'maxzoom': 14,
  };
  final water = layers.indexWhere((l) => '${l['id']}'.startsWith('water'));
  (style['layers'] as List).insert(water < 0 ? layers.length : water, {
    'id': 'hills',
    'type': 'hillshade',
    'source': 'terrain',
    'paint': {'hillshade-exaggeration': 0.35},
  });
  return jsonEncode(style);
}

const _overlays = {
  'rail': 'https://tiles.openrailwaymap.org/standard/{z}/{x}/{y}.png',
  'sea': 'https://tiles.openseamap.org/seamark/{z}/{x}/{y}.png',
};

/// The base style with the chosen rail / waterway tile layers on top.
String composeStyle(String base,
    {required bool satellite, required bool rail, required bool sea}) {
  final chosen = [if (rail) 'rail', if (sea) 'sea'];
  final source = satellite ? satelliteStyle : base;
  if (chosen.isEmpty || !source.startsWith('{')) return source;
  final style = jsonDecode(source) as Map<String, dynamic>;
  for (final id in chosen) {
    (style['sources'] as Map<String, dynamic>)[id] = {
      'type': 'raster',
      'tiles': [_overlays[id]],
      'tileSize': 256,
    };
    (style['layers'] as List).add({'id': id, 'type': 'raster', 'source': id});
  }
  return jsonEncode(style);
}

Future<File> _file() async => File(
    '${(await getApplicationSupportDirectory()).path}/style_v2.json');

Future<String> _fetch() async {
  final style = prepareStyle(await httpText(Uri.parse(styleUrl)));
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
