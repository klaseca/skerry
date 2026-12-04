///|
struct EngineGeometry {
  hit : Int32
}

///|
impl @text.TextGeometry for EngineGeometry with fn caret_rect(_, index) {
  @foundation.Rect(x=index.to_double() * 3.0, y=0.0, width=0.0, height=12.0)
}

///|
impl @text.TextGeometry for EngineGeometry with fn hit_test(self, _) {
  self.hit
}

///|
impl @text.TextGeometry for EngineGeometry with fn selection_rects(
  _,
  start,
  end,
) {
  if start == end {
    []
  } else {
    [
      @foundation.Rect(x=1.0, y=0.0, width=2.0, height=12.0),
      @foundation.Rect(x=10.0, y=0.0, width=3.0, height=12.0),
    ]
  }
}

///|
impl @text.TextGeometry for EngineGeometry with fn payload_bytes(_) {
  Some(0)
}

///|
struct ProbeTextEngine {
  layouts : Ref[Int32]
  disposals : Ref[Int32]
  before_layout : () -> Unit
}

///|
impl @text.TextEngine for ProbeTextEngine with fn layout(self, input) {
  self.layouts.val += 1
  (self.before_layout)()
  @text.TextLayoutResult(
    lines=[
      {
        text: input.text,
        x: 0.0,
        y: 0.0,
        width: 42.0,
        height: 12.0,
        baseline: 9.0,
      },
    ],
    size=@foundation.Size(width=42.0, height=12.0),
    baseline=9.0,
    geometry=EngineGeometry::{ hit: 2, },
  )
}

///|
impl @text.TextEngine for ProbeTextEngine with fn minimum_width(_, _, _) {
  17.0
}

///|
impl @text.TextEngine for ProbeTextEngine with fn dispose(self) {
  self.disposals.val += 1
}

///|
test "a complete engine supplies layout intrinsic width and geometry" {
  let layouts = Ref(0)
  let disposals = Ref(0)
  let system = @text.TextLayoutSystem(() => ProbeTextEngine::{
    layouts,
    disposals,
    before_layout: fn() { () },
  })
  defer system.dispose()
  let input = @text.TextLayoutInput(text="abcdef", max_width=Some(10.0))
  let result = system.layout(input)
  assert_eq(result.lines.map(line => line.text), ["abcdef"])
  assert_eq(result.size, @foundation.Size(width=42.0, height=12.0))
  assert_eq(
    system.minimum_width("abcdef", @foundation.FontSpec::default()),
    17.0,
  )
  assert_eq(result.hit_test(@foundation.Point(x=0.0, y=0.0)), 2)
  assert_eq(result.caret_rect(2).origin.x, 6.0)
  assert_eq(result.selection_rects(0, 3).map(rect => rect.size.width), [
    2.0, 3.0,
  ])
  ignore(system.layout(input))
  assert_eq(layouts.val, 1)
  assert_eq(system.cache_stats().layout_hits, 1)
}

///|
test "sessions release shared fonts only after the last owner and keep independent caches" {
  let creations = Ref(0)
  let layouts = Ref(0)
  let disposals = Ref(0)
  let font_releases = Ref(0)
  let system = @text.TextLayoutSystem(
    fn() {
      creations.val += 1
      ProbeTextEngine::{ layouts, disposals, before_layout: fn() { () }, }
    },
    dispose=fn() { font_releases.val += 1 },
  )
  let first = system.new_session()
  let second = system.new_session()
  system.dispose()
  assert_eq(creations.val, 0)
  assert_eq(font_releases.val, 0)
  let input = @text.TextLayoutInput(text="abc")
  let retained = first.layout(input)
  ignore(first.layout(input))
  ignore(second.layout(input))
  assert_eq(creations.val, 2)
  assert_eq(layouts.val, 2)
  assert_eq(second.cache_stats().layout_hits, 0)
  first.dispose()
  first.dispose()
  assert_eq(disposals.val, 1)
  assert_eq(font_releases.val, 0)
  ignore(second.layout(input))
  assert_eq(second.cache_stats().layout_hits, 1)
  second.dispose()
  assert_eq(disposals.val, 2)
  assert_eq(font_releases.val, 1)
  assert_eq(retained.caret_rect(2).origin.x, 6.0)
  assert_eq(second.cache_stats().payload_bytes, 0)
}

///|
test "disposing during layout waits for the active request before releasing native resources" {
  let layouts = Ref(0)
  let disposals = Ref(0)
  let releases = Ref(0)
  let current : Ref[@text.TextLayoutSystem?] = Ref(None)
  let during = Ref((-1, -1))
  let system = @text.TextLayoutSystem(
    () => ProbeTextEngine::{
      layouts,
      disposals,
      before_layout: fn() {
        current.val.unwrap().dispose()
        during.val = (disposals.val, releases.val)
      },
    },
    dispose=fn() { releases.val += 1 },
  )
  current.val = Some(system)
  let result = system.layout(@text.TextLayoutInput(text="abc"))
  assert_eq(result.size.width, 42.0)
  assert_eq(during.val, (0, 0))
  assert_eq(disposals.val, 1)
  assert_eq(releases.val, 1)
  assert_eq(system.cache_stats().layout_entries, 0)
  assert_eq(
    system.layout(@text.TextLayoutInput(text="abc")).size,
    @foundation.Size::zero(),
  )
  assert_eq(system.minimum_width("abc", @foundation.FontSpec::default()), 0.0)
  assert_eq(layouts.val, 1)
}

///|
test "disposing an unused service releases its resources without constructing an engine" {
  let creations = Ref(0)
  let releases = Ref(0)
  let system = @text.TextLayoutSystem(
    fn() {
      creations.val += 1
      ProbeTextEngine::{
        layouts: Ref(0),
        disposals: Ref(0),
        before_layout: fn() { () },
      }
    },
    dispose=fn() { releases.val += 1 },
  )
  system.dispose()
  system.dispose()
  assert_eq(creations.val, 0)
  assert_eq(releases.val, 1)
}
