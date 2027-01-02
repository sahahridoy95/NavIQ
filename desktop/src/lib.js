// Pure helpers, tested with `npm test`.
export const latinLabels = style => {
  for (const layer of style.layers) {
    const field = layer.layout?.['text-field'];
    if (field && JSON.stringify(field).includes('name'))
      layer.layout['text-field'] = ['coalesce', ['get', 'name_en'], ['get', 'name:latin'], ['get', 'name']];
  }
  return style;
};
export const distance = m => m < 1000 ? `${Math.round(m)} মি` : `${(m / 1000).toFixed(1)} কিমি`;
export const duration = s => {
  const min = Math.round(s / 60);
  return min < 60 ? `${min} মিনিট` : `${Math.floor(min / 60)} ঘণ্টা ${min % 60} মিনিট`;
};
