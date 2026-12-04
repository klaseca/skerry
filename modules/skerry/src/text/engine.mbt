///|
/// Creates a text service and its resources before the application is mounted.
/// A renderer is selected independently; either factory may report an error.
pub type TextLayoutFactory = () -> TextLayoutSystem raise

///|
/// A paragraph-layout implementation. Geometry and line breaking belong here;
/// renderers consume the resulting line placements without measuring again.
/// `dispose` is required even for engines that own no native resources.
pub(open) trait TextEngine {
  fn layout(Self, TextLayoutInput) -> TextLayoutResult
  fn minimum_width(Self, String, @foundation.FontSpec) -> Double
  fn dispose(Self) -> Unit
  /// Drop implementation-owned caches, applying the session's cache policy.
  /// Results previously returned by layout must remain valid.
  fn reset(Self, Bool) -> Unit = _
  /// Optional, side-effect-free statistics. May be read after dispose; must not
  /// measure text, read reactive state or access released native resources.
  fn stats(Self) -> TextEngineStats = _
}

///|
impl TextEngine with fn reset(_, _) {
  ()
}

///|
impl TextEngine with fn stats(_) {
  TextEngineStats()
}

///|
pub(all) struct TextEngineStats {
  measure_count : Int32
  hits : Int32
  entries : Int32
  payload_bytes : Int32
  evictions : Int32
}

///|
pub fn TextEngineStats::TextEngineStats(
  measure_count~ : Int32 = 0,
  hits~ : Int32 = 0,
  entries~ : Int32 = 0,
  payload_bytes~ : Int32 = 0,
  evictions~ : Int32 = 0,
) -> TextEngineStats {
  { measure_count, hits, entries, payload_bytes, evictions, }
}
