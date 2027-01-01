/// Keeps one download well under MapLibre's 6,000 tile limit (zoom 5-14).
bool areaSmallEnough(double latSpan, double lonSpan) =>
    latSpan > 0 && lonSpan > 0 && latSpan <= 0.8 && lonSpan <= 0.8;
