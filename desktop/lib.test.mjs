import test from 'node:test';
import assert from 'node:assert';
import { latinLabels, distance, duration } from './src/lib.js';

test('labels switch to Latin, road numbers stay', () => {
  const s = latinLabels({ layers: [
    { layout: { 'text-field': ['get', 'name:nonlatin'] } },
    { layout: { 'text-field': ['get', 'ref'] } }, {}] });
  assert.equal(s.layers[0].layout['text-field'][0], 'coalesce');
  assert.equal(s.layers[1].layout['text-field'][1], 'ref');
});
test('distance and time', () => {
  assert.equal(distance(1500), '1.5 কিমি');
  assert.equal(duration(3900), '1 ঘণ্টা 5 মিনিট');
});
