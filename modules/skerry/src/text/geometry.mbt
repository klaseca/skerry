///|
/// Immutable text-local geometry. Indices use Unicode scalar boundaries, matching
/// Skerry's current editor; native implementations convert their own index units.
/// Rectangles use logical units and exclude placement, clipping and scrolling.
pub(open) trait TextGeometry {
  /// Return a caret in layout coordinates, clamping indices outside the text.
  fn caret_rect(Self, Int32) -> @foundation.Rect
  /// Return the closest valid scalar boundary, including outside layout bounds.
  fn hit_test(Self, @foundation.Point) -> Int32
  /// Return independent rectangles; a selection can occupy several visual runs.
  fn selection_rects(Self, Int32, Int32) -> Array[@foundation.Rect]
  /// Pure retained-payload accounting, or None to bypass caching. Excludes fixed
  /// object overhead; implementations must not retain an engine's mutable data.
  fn payload_bytes(Self) -> Int32? = _
}

///|
impl TextGeometry with fn payload_bytes(_) {
  None
}

///|
priv struct MetricsLineGeometry {
  start : Int32
  positions : Array[Double]
  y : Double
  height : Double
}

///|
priv struct MetricsTextGeometry {
  lines : Array[MetricsLineGeometry]
}

///|
fn MetricsLineGeometry::x(self : Self, index : Int32) -> Double {
  if self.positions.is_empty() {
    0.0
  } else {
    self.positions[(index - self.start).max(0).min(self.positions.length() - 1)]
  }
}

///|
fn MetricsLineGeometry::end(self : Self) -> Int32 {
  self.start + (self.positions.length() - 1).max(0)
}

///|
impl TextGeometry for MetricsTextGeometry with fn caret_rect(self, index) {
  guard !self.lines.is_empty() else {
    return @foundation.Rect(x=0.0, y=0.0, width=0.0, height=0.0)
  }
  let mut selected = self.lines[0]
  for line in self.lines {
    if line.start <= index {
      selected = line
    } else {
      break
    }
  }
  @foundation.Rect(
    x=selected.x(index),
    y=selected.y,
    width=0.0,
    height=selected.height,
  )
}

///|
impl TextGeometry for MetricsTextGeometry with fn hit_test(self, point) {
  guard !self.lines.is_empty() else { return 0 }
  let mut selected = self.lines[0]
  for line in self.lines {
    if point.y >= line.y {
      selected = line
    } else {
      break
    }
  }
  let mut best = 0
  let mut distance = @double.infinity
  for index, x in selected.positions {
    let candidate = (point.x - x).abs()
    if candidate < distance {
      best = index
      distance = candidate
    }
  }
  selected.start + best
}

///|
impl TextGeometry for MetricsTextGeometry with fn selection_rects(
  self,
  start,
  end,
) {
  let result : Array[@foundation.Rect] = []
  let lo = start.min(end).max(0)
  let hi = start.max(end).max(0)
  for line in self.lines {
    let from = lo.max(line.start)
    let to = hi.min(line.end())
    if from < to {
      let left = line.x(from)
      let right = line.x(to)
      result.push(
        @foundation.Rect(
          x=left.min(right),
          y=line.y,
          width=(right - left).abs(),
          height=line.height,
        ),
      )
    }
  }
  result
}

///|
impl TextGeometry for MetricsTextGeometry with fn payload_bytes(self) {
  let mut bytes = 0
  for line in self.lines {
    guard cache_payload_add(bytes, 1, 32) is Some(next) else { return None }
    guard cache_payload_add(next, line.positions.length(), 8) is Some(next) else {
      return None
    }
    bytes = next
  }
  Some(bytes)
}

///|
fn metrics_text_geometry(
  system : MetricsTextEngine,
  input : TextLayoutInput,
  base : TextMetrics,
  lines : Array[TextLayoutLine],
) -> &TextGeometry {
  if lines.length() == 1 {
    return MetricsTextGeometry::{
      lines: [
        {
          start: 0,
          positions: base.caret_positions.copy(),
          y: 0.0,
          height: base.line_height,
        },
      ],
    }
  }
  let source = input.text.to_array()
  let result : Array[MetricsLineGeometry] = []
  let mut start = 0
  for line in lines {
    let metrics = system.measure(
      TextMeasureInput(text=line.text, font=input.font),
    )
    result.push({
      start,
      positions: metrics.caret_positions.copy(),
      y: line.y,
      height: line.height,
    })
    start += line.text.char_length()
    if source.get(start) is Some('\n') {
      start += 1
    }
  }
  MetricsTextGeometry::{ lines: result, }
}
