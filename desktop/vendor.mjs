// Copies the map library next to the page; the app loads nothing from a CDN.
import { copyFileSync, mkdirSync } from 'node:fs';
mkdirSync('src/vendor', { recursive: true });
for (const f of ['maplibre-gl.js', 'maplibre-gl.css'])
  copyFileSync(`node_modules/maplibre-gl/dist/${f}`, `src/vendor/${f}`);
