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
  // Soft directional light and height-graded walls for the 3D buildings.
  style['light'] = {
    'anchor': 'viewport',
    'position': [1.5, 210, 35],
    'intensity': 0.4,
  };
  for (final layer in layers) {
    if (layer['type'] != 'fill-extrusion') continue;
    final paint =
        (layer['paint'] ??= <String, dynamic>{}) as Map<String, dynamic>;
    paint['fill-extrusion-color'] = [
      'interpolate',
      ['linear'],
      ['coalesce', ['get', 'render_height'], 6],
      0,
      '#e4dcd0',
      30,
      '#cfd8e3',
      120,
      '#a9bbd0',
    ];
    paint['fill-extrusion-vertical-gradient'] = true;
  }
  return jsonEncode(style);
}

/// Satellite with the base map's roads, names and 3D buildings on top.
String hybridStyle(String base) {
  final satellite = jsonDecode(satelliteStyle) as Map<String, dynamic>;
  final style = jsonDecode(base) as Map<String, dynamic>;
  (style['sources'] as Map<String, dynamic>)['satellite'] =
      (satellite['sources'] as Map)['satellite'];
  final layers = <Map<String, dynamic>>[
    {
      'id': 'satellite',
      'type': 'raster',
      'source': 'satellite',
      // Colour grading: richer and crisper than the raw mosaic.
      'paint': {'raster-saturation': 0.2, 'raster-contrast': 0.12},
    }
  ];
  for (final layer in (style['layers'] as List).cast<Map<String, dynamic>>()) {
    final paint =
        Map<String, dynamic>.from((layer['paint'] as Map?) ?? const {});
    switch (layer['type']) {
      case 'symbol':
        paint['text-color'] = '#ffffff';
        paint['text-halo-color'] = 'rgba(0,0,0,0.8)';
        paint['text-halo-width'] = 1.4;
      case 'line' when layer['source-layer'] == 'transportation':
        paint['line-opacity'] = 0.4;
      case 'fill-extrusion':
        paint['fill-extrusion-opacity'] = 0.8;
      default:
        continue;
    }
    layers.add({...layer, 'paint': paint});
  }
  style['layers'] = layers;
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
  final source = !satellite
      ? base
      : base.startsWith('{')
          ? hybridStyle(base)
          : satelliteStyle;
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
    '${(await getApplicationSupportDirectory()).path}/style_v3.json');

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
