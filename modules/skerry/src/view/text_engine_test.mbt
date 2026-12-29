///|
struct CustomTextGeometry {
  hits : Ref[Int32]
}

///|
impl @text.TextGeometry for CustomTextGeometry with fn caret_rect(_, index) {
  @foundation.Rect(x=index.to_double() * 3.0, y=0.0, width=0.0, height=12.0)
}

///|
impl @text.TextGeometry for CustomTextGeometry with fn hit_test(self, _) {
  self.hits.val += 1
  2
}

///|
impl @text.TextGeometry for CustomTextGeometry with fn selection_rects(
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
impl @text.TextGeometry for CustomTextGeometry with fn payload_bytes(_) {
  Some(0)
}

///|
struct CustomTextEngine {
  layouts : Ref[Int32]
  hits : Ref[Int32]
  disposals : Ref[Int32]
}

///|
impl @text.TextEngine for CustomTextEngine with fn layout(self, input) {
  self.layouts.val += 1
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
    geometry=CustomTextGeometry::{ hits: self.hits, },
  )
}

///|
impl @text.TextEngine for CustomTextEngine with fn minimum_width(_, _, _) {
  17.0
}

///|
impl @text.TextEngine for CustomTextEngine with fn dispose(self) {
  self.disposals.val += 1
}

///|
test "text uses engine intrinsics and records alignment before replay" {
  let layouts = Ref(0)
  let hits = Ref(0)
  let disposals = Ref(0)
  let system = @text.TextLayoutSystem(() => CustomTextEngine::{
    layouts,
    hits,
    disposals,
  })
  defer system.dispose()
  let measure = @view.text_measure(
    "engine",
    @foundation.FontSpec::default(),
    system,
  )
  assert_eq(measure(100.0, 20.0).min_width, 17.0)
  let root = @runtime.mount(
    fn() {
      @fixture.text(
        "engine",
        style=@fixture.TextStyle().frame(
          @style.BoxStyle().width(100.0).height(20.0).align(TextEnd),
        ),
      )
    },
    text_layout_system=system,
  )
  let scene = root.record_scene(size=@foundation.Size(width=100.0, height=20.0))
  let calls = layouts.val
  root.dispose()
  assert_eq(disposals.val, 1)
  let recorder = text_color_recorder()
  scene.replay(recorder)
  scene.replay(recorder)
  assert_eq(layouts.val, calls)
  assert_eq(recorder.runs.length(), 2)
  assert_eq(recorder.runs[0].frame.origin.x, 58.0)
  assert_eq(recorder.runs[0].baseline, 9.0)
}

///|
// test "text input delegates pointer positions caret and disjoint selection geometry" {
//   let layouts = Ref(0)
//   let hits = Ref(0)
//   let disposals = Ref(0)
//   let system = @text.TextLayoutSystem(() => CustomTextEngine::{
//     layouts,
//     hits,
//     disposals,
//   })
//   defer system.dispose()
//   let value = @reactive.signal("abcd")
//   let selection_color = @foundation.Color::rgb(r=230, g=20, b=100)
//   let root = @fixture.mount(
//     fn() {
//       @legacy.text_input(
//         value~,
//         style=@legacy.TextInputStyle()
//           .selection_color(selection_color)
//           .surface(@style.BoxStyle().width(120.0).height(36.0)),
//       )
//     },
//     text_layout_system=system,
//   )
//   defer root.dispose()
//   let size = @foundation.Size(width=160.0, height=60.0)
//   assert_true(root.pointer_down(size~, point=@foundation.Point(x=10.0, y=10.0)))
//   assert_true(root.pointer_up(size~, point=@foundation.Point(x=10.0, y=10.0)))
//   assert_true(hits.val > 0)
//   assert_true(root.key_down(test_shift_key_event(KeyArrowRight)))
//   let recorder = text_color_recorder()
//   root.paint(recorder, size~)
//   let widths = recorder.fills.filter_map(fill => {
//     if fill.1 == selection_color {
//       Some(fill.0.size.width)
//     } else {
//       None
//     }
//   })
//   assert_eq(widths, [2.0, 3.0])
//   assert_true(root.text_input("X"))
//   assert_eq(value.get(), "abXd")
// }
