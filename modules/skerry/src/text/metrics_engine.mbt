///|
priv struct MetricsTextEngine {
  provider : TextMetricsProvider
  mut measure_count : Int32
  mut cache_enabled : Bool
  mut cache_generation : Int32
  mut disposed : Bool
  metrics_cache : TextCache[MeasureCacheKey, TextMetrics]
}

///|
/// Build the current simple text engine from borrowed single-line measurements.
/// The containing text service owns any resources captured by the provider.
pub fn metrics_engine(provider : TextMetricsProvider) -> &TextEngine {
  MetricsTextEngine::{
    provider,
    measure_count: 0,
    cache_enabled: true,
    cache_generation: 0,
    disposed: false,
    metrics_cache: TextCache::new(METRICS_CACHE_CAPACITY),
  }
}

///|
impl TextEngine for MetricsTextEngine with fn layout(self, input) {
  layout_from_metrics(self, input)
}

///|
impl TextEngine for MetricsTextEngine with fn minimum_width(self, text, font) {
  let mut width = 0.0
  for char in text {
    if char == '\n' {
      continue
    }
    let metrics = self.measure(
      TextMeasureInput(text=String::from_array([char]), font~),
    )
    width = width.max(metrics.width)
  }
  width
}

///|
impl TextEngine for MetricsTextEngine with fn reset(self, cache) {
  self.cache_generation += 1
  self.cache_enabled = cache
  self.metrics_cache.clear()
}

///|
impl TextEngine for MetricsTextEngine with fn stats(self) {
  TextEngineStats(
    measure_count=self.measure_count,
    hits=self.metrics_cache.hits,
    entries=self.metrics_cache.entries.length(),
    payload_bytes=self.metrics_cache.payload_bytes,
    evictions=self.metrics_cache.evictions,
  )
}

///|
impl TextEngine for MetricsTextEngine with fn dispose(self) {
  guard !self.disposed else { return }
  self.disposed = true
  self.cache_enabled = false
  self.cache_generation += 1
  self.metrics_cache.clear()
}
