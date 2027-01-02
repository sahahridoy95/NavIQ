/// EOX Sentinel-2 cloudless 2025 (CC BY-NC-SA 4.0, non-commercial). About 10 m per pixel, so the
/// source stops at zoom 14 and the map enlarges it beyond that.
const satelliteStyle = '{"version":8,'
    '"glyphs":"https://tiles.openfreemap.org/fonts/{fontstack}/{range}.pbf",'
    '"sources":{"satellite":{'
    '"type":"raster","tileSize":256,"maxzoom":14,"tiles":['
    '"https://tiles.maps.eox.at/wmts/1.0.0/s2cloudless-2025_3857/default/g/{z}/{y}/{x}.jpg"'
    ']}},"layers":[{"id":"satellite","type":"raster","source":"satellite"}]}';

const satelliteCredit = 'EOxCloudless cloudless.eox.at by EOX '
    '(modified Copernicus Sentinel data 2025)';
