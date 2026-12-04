///|
pub(all) struct TextLayoutInput {
  text : String
  font : @foundation.FontSpec
  max_width : Double?
}

///|
pub(all) struct TextLayoutLine {
  text : String
  x : Double
  y : Double
  width : Double
  height : Double
  baseline : Double
}

///|
pub struct TextLayoutResult {
  lines : Array[TextLayoutLine]
  size : @foundation.Size
  baseline : Double
  priv geometry : &TextGeometry
}

///|
/// Geometry is an immutable snapshot, independent of subsequent engine requests.
/// Lines describe the current string-drawing path; shaped glyph resources will
/// extend that path when a shaping engine is integrated.
pub fn TextLayoutResult::TextLayoutResult(
  lines~ : Array[TextLayoutLine],
  size~ : @foundation.Size,
  baseline~ : Double,
  geometry~ : &TextGeometry,
) -> TextLayoutResult {
  { lines, size, baseline, geometry, }
}

///|
pub fn TextLayoutResult::caret_rect(
  self : Self,
  index : Int32,
) -> @foundation.Rect {
  self.geometry.caret_rect(index)
}

///|
pub fn TextLayoutResult::hit_test(
  self : Self,
  point : @foundation.Point,
) -> Int32 {
  self.geometry.hit_test(point)
}

///|
pub fn TextLayoutResult::selection_rects(
  self : Self,
  start : Int32,
  end : Int32,
) -> Array[@foundation.Rect] {
  self.geometry.selection_rects(start, end)
}

///|
pub(all) struct TextMeasureInput {
  text : String
  font : @foundation.FontSpec
}

///|
pub(all) struct TextMetrics {
  width : Double
  line_height : Double
  baseline : Double
  caret_positions : Array[Double]
}

///|
pub struct TextMetricsProvider {
  priv measure : (TextMeasureInput) -> TextMetrics
}

///|
pub fn TextLayoutInput::TextLayoutInput(
  text~ : String,
  font~ : @foundation.FontSpec = @foundation.FontSpec::default(),
  max_width~ : Double? = None,
) -> TextLayoutInput {
  { text, font, max_width, }
}

///|
pub fn TextMeasureInput::TextMeasureInput(
  text~ : String,
  font~ : @foundation.FontSpec = @foundation.FontSpec::default(),
) -> TextMeasureInput {
  { text, font, }
}

///|
pub fn TextMetrics::TextMetrics(
  width~ : Double,
  line_height~ : Double,
  baseline~ : Double,
  caret_positions~ : Array[Double],
) -> TextMetrics {
  { width, line_height, baseline, caret_positions, }
}

///|
pub fn TextMetricsProvider::TextMetricsProvider(
  measure~ : (TextMeasureInput) -> TextMetrics,
) -> TextMetricsProvider {
  { measure, }
}

///|
/// A session owns its engine and bounded layout cache. Related sessions may
/// share font resources; the last disposed session releases those resources.
pub struct TextLayoutSystem {
  priv source : TextEngineSource
  priv mut engine : &TextEngine?
  priv mut disposed : Bool
  priv mut released : Bool
  priv mut active_calls : Int32
  priv mut cache_enabled : Bool
  priv mut cache_generation : Int32
  priv layout_cache : TextCache[LayoutCacheKey, TextLayoutResult]
}

///|
priv struct TextEngineSource {
  create_engine : () -> &TextEngine
  release : () -> Unit
  mut sessions : Int32
}

///|
/// Configure per-session engines and optionally own shared resources (fonts,
/// for example). Each factory call must return a fresh engine. `dispose` releases
/// shared resources once, after all sessions and active requests finish.
///
/// ```mbt check
/// test {
///   let service = @text.TextLayoutSystem(() => {
///     @text.metrics_engine(
///       TextMetricsProvider(measure=fn(_) {
///         TextMetrics(width=16.0, line_height=12.0, baseline=9.0, caret_positions=[
///           0.0, 8.0, 16.0,
///         ])
///       }),
///     )
///   })
///   let session = service.new_session()
///   defer session.dispose()
///   service.dispose()
///   let layout = session.layout(TextLayoutInput(text="ab"))
///   assert_eq(layout.hit_test(@foundation.Point(x=7.0, y=0.0)), 1)
///   assert_eq(layout.caret_rect(1).origin.x, 8.0)
///   assert_eq(layout.selection_rects(0, 2)[0].size.width, 16.0)
/// }
/// ```
pub fn TextLayoutSystem::TextLayoutSystem(
  create_engine : () -> &TextEngine,
  cache~ : Bool = true,
  dispose~ : () -> Unit = fn() { () },
) -> TextLayoutSystem {
  {
    source: { create_engine, release: dispose, sessions: 1, },
    engine: None,
    disposed: false,
    released: false,
    active_calls: 0,
    cache_enabled: cache,
    cache_generation: 0,
    layout_cache: TextCache::new(LAYOUT_CACHE_CAPACITY),
  }
}

///|
/// Adapt single-line metrics using Skerry's simple character-wrapping engine.
/// The measurement callback is borrowed by each session; it must stay valid
/// until those sessions are disposed. Native owners use an engine factory.
pub fn TextLayoutSystem::from_metrics(
  provider : TextMetricsProvider,
  cache~ : Bool = true,
) -> TextLayoutSystem {
  TextLayoutSystem(() => metrics_engine(provider), cache~)
}

///|
/// Create independent caches over the same font resources. Dispose each session;
/// disposing its source service does not invalidate already created sessions.
pub fn TextLayoutSystem::new_session(self : Self) -> TextLayoutSystem {
  guard !self.disposed else { abort("Text layout session has been disposed") }
  self.source.sessions += 1
  {
    source: self.source,
    engine: None,
    disposed: false,
    released: false,
    active_calls: 0,
    cache_enabled: self.cache_enabled,
    cache_generation: 0,
    layout_cache: TextCache::new(LAYOUT_CACHE_CAPACITY),
  }
}

///|
fn TextLayoutSystem::get_engine(self : Self) -> &TextEngine {
  guard !self.disposed else { abort("Text layout session has been disposed") }
  match self.engine {
    Some(engine) => engine
    None => {
      let engine = (self.source.create_engine)()
      self.engine = Some(engine)
      engine.reset(self.cache_enabled)
      engine
    }
  }
}

///|
/// Number of metric requests reported by the active engine. This is zero for
/// engines that do not expose a separate measurement stage.
pub fn TextLayoutSystem::measure_count(self : Self) -> Int32 {
  self.engine.map(engine => engine.stats().measure_count).unwrap_or(0)
}

///|
/// The active engine's minimum unbreakable width, in logical units.
pub fn TextLayoutSystem::minimum_width(
  self : Self,
  text : String,
  font : @foundation.FontSpec,
) -> Double {
  guard !self.disposed else { return 0.0 }
  self.active_calls += 1
  defer self.finish_call()
  self.get_engine().minimum_width(text, font)
}

///|
/// Layout is cached by text, font and width. A disposed session returns an empty
/// result, allowing an in-flight UI measurement to finish after root disposal.
pub fn TextLayoutSystem::layout(
  self : Self,
  input : TextLayoutInput,
) -> TextLayoutResult {
  guard !self.disposed else {
    return TextLayoutResult(
      lines=[],
      size=@foundation.Size::zero(),
      baseline=0.0,
      geometry=MetricsTextGeometry::{ lines: [], },
    )
  }
  self.active_calls += 1
  defer self.finish_call()
  let engine = self.get_engine()
  let generation = self.cache_generation
  let key : LayoutCacheKey = {
    text: input.text,
    font: input.font,
    max_width: input.max_width.map(width => {
      if width <= 0.0 {
        0.0
      } else {
        width
      }
    }),
  }
  let cacheable = self.cache_enabled &&
    input.text.length() <= CACHE_PAYLOAD_LIMIT / 2 &&
    key == key
  if cacheable && self.layout_cache.get(key) is Some(layout) {
    return layout.copy()
  }
  let layout = engine.layout(input)
  if cacheable &&
    generation == self.cache_generation &&
    layout_payload_bytes(input, layout) is Some(bytes) {
    if generation == self.cache_generation {
      self.layout_cache.put(key, layout.copy(), bytes)
    }
  }
  layout
}

///|
/// Release this session's native resources and cached data. Idempotent; other
/// sessions remain usable. Diagnostic counters remain readable after disposal.
pub fn TextLayoutSystem::dispose(self : Self) -> Unit {
  guard !self.disposed else { return }
  self.disposed = true
  self.cache_enabled = false
  self.cache_generation += 1
  self.layout_cache.clear()
  if self.engine is Some(engine) {
    engine.reset(false)
  }
  self.release_if_idle()
}

///|
fn TextLayoutSystem::finish_call(self : Self) -> Unit {
  self.active_calls -= 1
  self.release_if_idle()
}

///|
fn TextLayoutSystem::release_if_idle(self : Self) -> Unit {
  guard self.disposed && !self.released && self.active_calls == 0 else {
    return
  }
  self.released = true
  if self.engine is Some(engine) {
    engine.dispose()
  }
  self.source.sessions -= 1
  if self.source.sessions == 0 {
    (self.source.release)()
  }
}
