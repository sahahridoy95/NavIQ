import { latinLabels, distance, duration } from './lib.js';

const SUPABASE = 'https://dsecexbwcdqcgjjsykbk.supabase.co/rest/v1/reports';
const KEY = 'sb_publishable_jX4-xf9O9lhAm4ijiBnDNg_RaV_2I1a'; // public by design
const CATEGORIES = [
  ['🏥', 'হাসপাতাল', '"amenity"="hospital"'], ['💊', 'ফার্মেসি', '"amenity"="pharmacy"'],
  ['🍽️', 'রেস্টুরেন্ট', '"amenity"="restaurant"'], ['🏧', 'এটিএম', '"amenity"="atm"'],
  ['⛽', 'পাম্প', '"amenity"="fuel"'], ['🚌', 'বাস স্ট্যান্ড', '"amenity"="bus_station"'],
  ['🚆', 'রেল স্টেশন', '"railway"="station"'], ['⛴️', 'লঞ্চ ঘাট', '"amenity"="ferry_terminal"'],
  ['🏨', 'হোটেল', '"tourism"="hotel"'], ['👮', 'থানা', '"amenity"="police"'],
];
const KINDS = { accident: ['💥', 'দুর্ঘটনা', '#e5484d'], jam: ['🚦', 'জ্যাম', '#f76b15'],
  closed: ['⛔', 'রাস্তা বন্ধ', '#8e4ec6'], flood: ['🌊', 'জলাবদ্ধতা', '#0090ff'], hazard: ['⚠️', 'বিপদ', '#d9a400'] };
const $ = id => document.getElementById(id);
const json = async (url, options) => {
  const r = await fetch(url, options);
  if (!r.ok) throw new Error(r.status);
  return r.json();
};
const info = text => { $('info').textContent = text; };

const style = latinLabels(await json('https://tiles.openfreemap.org/styles/liberty'));
const map = new maplibregl.Map({ container: 'map', style, center: [90.4125, 23.8103], zoom: 15, pitch: 55, maxPitch: 70 });
map.addControl(new maplibregl.NavigationControl({ visualizePitch: true }), 'bottom-right');
map.addControl(new maplibregl.GeolocateControl({ trackUserLocation: true, positionOptions: { enableHighAccuracy: true } }), 'bottom-right');

const raster = (tiles, attribution, maxzoom = 19) => ({ type: 'raster', tiles: [tiles], tileSize: 256, maxzoom, attribution });
map.on('load', () => {
  map.addSource('dem', { type: 'raster-dem', encoding: 'terrarium', tileSize: 256, maxzoom: 14, attribution: 'Terrain: Mapzen',
    tiles: ['https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png'] });
  map.setTerrain({ source: 'dem', exaggeration: 1.3 });
  const firstLabel = map.getStyle().layers.find(l => l.type === 'symbol')?.id;
  const add = (id, source, before) => {
    map.addSource(id, source);
    map.addLayer({ id, type: 'raster', source: id, layout: { visibility: 'none' } }, before);
  };
  add('satellite', raster('https://tiles.maps.eox.at/wmts/1.0.0/s2cloudless-2025_3857/default/g/{z}/{y}/{x}.jpg',
    'EOxCloudless cloudless.eox.at by EOX (modified Copernicus Sentinel data 2025)', 14), firstLabel);
  add('rail', raster('https://tiles.openrailwaymap.org/standard/{z}/{x}/{y}.png', '© OpenRailwayMap'));
  add('sea', raster('https://tiles.openseamap.org/seamark/{z}/{x}/{y}.png', '© OpenSeaMap'));
  map.addSource('route', { type: 'geojson', data: { type: 'FeatureCollection', features: [] } });
  const line = (id, color, width) => map.addLayer({ id, type: 'line', source: 'route',
    layout: { 'line-cap': 'round', 'line-join': 'round' }, paint: { 'line-color': color, 'line-width': width } });
  line('route-edge', '#fff', 9);
  line('route-line', '#1a73e8', 5.5);
  loadReports();
});

document.querySelectorAll('[data-layer]').forEach(box => box.onchange = () =>
  map.setLayoutProperty(box.dataset.layer, 'visibility', box.checked ? 'visible' : 'none'));
$('three').onchange = e => {
  map.setTerrain(e.target.checked ? { source: 'dem', exaggeration: 1.3 } : null);
  map.easeTo({ pitch: e.target.checked ? 55 : 0 });
};

// Names come from public data, so they are only ever set as text.
function pin(lngLat, icon, color) {
  const el = document.createElement('div');
  el.innerHTML = '<div class="pin"><span></span></div>';
  el.firstChild.style.setProperty('--c', color);
  el.querySelector('span').textContent = icon;
  return new maplibregl.Marker({ element: el, anchor: 'bottom' }).setLngLat(lngLat).addTo(map);
}

let target, targetPin, placePins = [];
function choose(lngLat) {
  target = lngLat;
  targetPin?.remove();
  targetPin = pin(lngLat, '🚩', '#ffb020');
  map.getSource('route')?.setData({ type: 'FeatureCollection', features: [] });
  info('গাড়ি, সাইকেল বা হাঁটা বাছুন');
}
map.on('contextmenu', e => choose(e.lngLat.toArray()));

function show(places, icon) {
  placePins.forEach(p => p.remove());
  placePins = [];
  $('results').replaceChildren(...places.map(([name, lngLat]) => {
    placePins.push(pin(lngLat, icon, '#0b6e99'));
    const li = document.createElement('li');
    li.textContent = name;
    li.onclick = () => { choose(lngLat); map.flyTo({ center: lngLat, zoom: 16 }); };
    return li;
  }));
  info(places.length ? '' : 'কিছু পাওয়া যায়নি');
}

let searching = false; // one request at a time, as the free services ask
async function once(task) {
  if (searching) return;
  searching = true;
  info('…');
  try { await task(); } catch { info('ইন্টারনেট সংযোগ দেখুন'); }
  searching = false;
}
$('search').onsubmit = e => {
  e.preventDefault();
  const q = $('q').value.trim();
  if (q) once(async () => {
    const find = extra => json(`https://nominatim.openstreetmap.org/search?format=jsonv2&limit=15&q=${encodeURIComponent(q)}${extra}`);
    let found = await find('&countrycodes=bd'); // Bangladesh first
    if (!found.length) { await new Promise(r => setTimeout(r, 1100)); found = await find(''); }
    show(found.map(p => [p.display_name, [+p.lon, +p.lat]]), '📍');
    if (found.length) map.flyTo({ center: [+found[0].lon, +found[0].lat], zoom: 14 });
  });
};
$('chips').append(...CATEGORIES.map(([icon, title, filter]) => {
  const b = document.createElement('button');
  b.textContent = icon;
  b.title = title;
  b.onclick = () => once(async () => {
    const c = map.getCenter();
    const body = new URLSearchParams({ data: `[out:json][timeout:20];nwr(around:3000,${c.lat},${c.lng})[${filter}];out center 150;` });
    const { elements } = await json('https://overpass-api.de/api/interpreter', { method: 'POST', body });
    const far = ({ lat, lon }) => Math.hypot(lat - c.lat, (lon - c.lng) * Math.cos(c.lat * Math.PI / 180));
    elements.sort((a, b) => far(a.center ?? a) - far(b.center ?? b));
    show(elements.filter(e => e.tags?.name).map(e => {
      const at = e.center ?? e;
      return [e.tags['name:bn'] || e.tags.name, [at.lon, at.lat]];
    }), icon);
  });
  return b;
}));

document.querySelectorAll('[data-mode]').forEach(b => b.onclick = () => {
  if (!target) return info('আগে গন্তব্য বাছুন (ডান-ক্লিক)');
  navigator.geolocation.getCurrentPosition(({ coords }) => route(b.dataset.mode, [coords.longitude, coords.latitude]),
    // No location on this computer: start from the middle of the screen.
    () => route(b.dataset.mode, map.getCenter().toArray()), { timeout: 8000 });
});
const route = (mode, from) => once(async () => {
  const data = await json(`https://routing.openstreetmap.de/routed-${mode}/route/v1/driving/${from};${target}?overview=full&geometries=geojson`);
  const r = data.routes[0];
  map.getSource('route').setData({ type: 'Feature', geometry: r.geometry });
  info(`${duration(r.duration)} · ${distance(r.distance)}`);
});

let reportPins = [];
async function loadReports() {
  const b = map.getBounds();
  try {
    const list = await json(`${SUPABASE}?select=kind,lat,lon&lat=gte.${b.getSouth()}&lat=lte.${b.getNorth()}&lon=gte.${b.getWest()}&lon=lte.${b.getEast()}&order=created_at.desc&limit=100`, { headers: { apikey: KEY } });
    reportPins.forEach(p => p.remove());
    reportPins = list.filter(r => KINDS[r.kind]).map(r => pin([r.lon, r.lat], KINDS[r.kind][0], KINDS[r.kind][2]));
  } catch { /* offline: keep what is shown */ }
}
setInterval(loadReports, 60000);

function dialog(...nodes) {
  $('body').replaceChildren(...nodes);
  $('dialog').showModal();
}
const text = t => Object.assign(document.createElement('p'), { textContent: t });
$('close').onclick = () => $('dialog').close();
$('report').onclick = () => {
  if (!target) return info('রিপোর্টের জায়গা ডান-ক্লিক করে বাছুন');
  dialog(...Object.entries(KINDS).map(([kind, [icon, name]]) => {
    const b = document.createElement('button');
    b.textContent = `${icon} ${name}`;
    b.onclick = async () => {
      $('dialog').close();
      try {
        const r = await fetch(SUPABASE, { method: 'POST', headers: { apikey: KEY, 'Content-Type': 'application/json', Prefer: 'return=minimal' },
          body: JSON.stringify({ kind, lat: target[1], lon: target[0] }) });
        if (!r.ok) throw new Error(r.status);
        info('রিপোর্ট পাঠানো হয়েছে');
        loadReports();
      } catch { info('পাঠানো যায়নি'); }
    };
    return b;
  }));
};
$('sos').onclick = () => dialog(...['999 জাতীয় জরুরি সেবা', '102 ফায়ার সার্ভিস', '16263 স্বাস্থ্য বাতায়ন', '333 তথ্য সেবা', '109 নারী ও শিশু নির্যাতন প্রতিরোধ', '1098 শিশু সহায়তা'].map(text));
$('about').onclick = () => dialog(text('NavIQ — প্রতিটি পথের সঙ্গী'), text('Developer: Hridoy Saha'), text('Made with Claude and GitHub'),
  text('© OpenStreetMap · OpenFreeMap · OSRM'));
map.on('moveend', (() => { let t; return () => { clearTimeout(t); t = setTimeout(loadReports, 1500); }; })());
