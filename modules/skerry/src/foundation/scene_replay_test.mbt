///|
struct ClipRecorder {
  stack : Array[@foundation.Rect]
  draws : Array[Array[@foundation.Rect]]
  mut pushes : Int32
  mut pops : Int32
}

///|
fn ClipRecorder::ClipRecorder() -> ClipRecorder {
  { stack: [], draws: [], pushes: 0, pops: 0, }
}

///|
fn ClipRecorder::record(self : ClipRecorder) -> Unit {
  self.draws.push(self.stack.copy())
}

///|
impl @foundation.SceneRenderer for ClipRecorder with fn clear(self, _) {
  self.record()
}

///|
impl @foundation.SceneRenderer for ClipRecorder with fn fill_rect(self, _, _) {
  self.record()
}

///|
impl @foundation.SceneRenderer for ClipRecorder with fn stroke_rect(
  self,
  _,
  _,
  _,
) {
  self.record()
}

///|
impl @foundation.SceneRenderer for ClipRecorder with fn fill_rounded_rect(
  self,
  _,
  _,
) {
  self.record()
}

///|
impl @foundation.SceneRenderer for ClipRecorder with fn stroke_rounded_rect(
  self,
  _,
  _,
  _,
) {
  self.record()
}

///|
impl @foundation.SceneRenderer for ClipRecorder with fn draw_line(
  self,
  _,
  _,
  _,
  _,
) {
  self.record()
}

///|
impl @foundation.SceneRenderer for ClipRecorder with fn draw_text(self, _) {
  self.record()
}

///|
impl @foundation.SceneRenderer for ClipRecorder with fn draw_image(self, _, _) {
  self.record()
}

///|
impl @foundation.SceneRenderer for ClipRecorder with fn with_opacity(_, _, draw) {
  draw()
}

///|
impl @foundation.SceneRenderer for ClipRecorder with fn push_clip(self, rect) {
  self.pushes += 1
  self.stack.push(rect)
}

///|
impl @foundation.SceneRenderer for ClipRecorder with fn pop_clip(self) {
  self.pops += 1
  ignore(self.stack.pop())
}

///|
test "scene replay reuses shared and recreated clips and preserves the caller stack" {
  let viewport = @foundation.Rect(x=0.0, y=0.0, width=100.0, height=80.0)
  let outside = @foundation.Rect(x=-1.0, y=-1.0, width=102.0, height=82.0)
  let a = @foundation.Rect(x=5.25, y=5.5, width=60.0, height=50.0)
  let b = @foundation.Rect(x=10.75, y=10.25, width=20.0, height=20.0)
  let scene = scene_test(renderer => {
    renderer.push_clip(a)
    for _ in 0..<3 {
      renderer.fill_rect(viewport, @foundation.Color::white())
    }
    renderer.push_clip(b)
    renderer.fill_rect(viewport, @foundation.Color::black())
    renderer.pop_clip()
    renderer.pop_clip()
    // Recreated by a sibling, with the same sequence of actual clips.
    renderer.push_clip(a)
    renderer.fill_rect(viewport, @foundation.Color::white())
    renderer.pop_clip()
    renderer.clear(@foundation.Color::transparent())
  })
  let recorder = ClipRecorder()
  recorder.stack.push(outside)
  scene.replay(recorder)
  assert_eq(recorder.draws, [
    [outside, viewport, a],
    [outside, viewport, a],
    [outside, viewport, a],
    [outside, viewport, a, b],
    [outside, viewport, a],
    [outside, viewport],
  ])
  assert_eq(recorder.pushes, 3)
  assert_eq(recorder.pops, 3)
  assert_eq(recorder.stack, [outside])
}

///|
test "scene replay changes sibling clips without collapsing equal effective rectangles" {
  let viewport = @foundation.Rect(x=0.0, y=0.0, width=100.0, height=80.0)
  let a = @foundation.Rect(x=5.25, y=5.5, width=60.0, height=50.0)
  let b = @foundation.Rect(x=10.75, y=10.25, width=20.0, height=20.0)
  let c = @foundation.Rect(x=15.5, y=15.75, width=30.0, height=30.0)
  let d = @foundation.Rect(x=16.25, y=16.75, width=20.0, height=20.0)
  let scene = scene_test(renderer => {
    renderer.push_clip(a)
    renderer.push_clip(b)
    renderer.fill_rect(viewport, @foundation.Color::white())
    renderer.pop_clip()
    renderer.push_clip(c)
    renderer.fill_rect(viewport, @foundation.Color::black())
    renderer.push_clip(d)
    renderer.fill_rect(viewport, @foundation.Color::white())
    renderer.pop_clip()
    renderer.pop_clip()
    renderer.pop_clip()
    renderer.push_clip(d)
    renderer.fill_rect(viewport, @foundation.Color::black())
    renderer.pop_clip()
  })
  let recorder = ClipRecorder()
  scene.replay(recorder)
  assert_eq(recorder.draws, [
    [viewport, a, b],
    [viewport, a, c],
    [viewport, a, c, d],
    [viewport, d],
  ])
  assert_eq(recorder.pushes, 6)
  assert_eq(recorder.pops, 6)
  assert_eq(recorder.stack, [])
}

///|
test "culled commands do not change the active clips and empty regions do no work" {
  let region = @foundation.Rect(x=5.0, y=5.0, width=4.0, height=4.0)
  let a = @foundation.Rect(x=0.0, y=0.0, width=40.0, height=40.0)
  let scene = scene_test(renderer => {
    renderer.push_clip(a)
    renderer.fill_rect(region, @foundation.Color::black())
    renderer.push_clip(
      @foundation.Rect(x=60.0, y=60.0, width=10.0, height=10.0),
    )
    renderer.fill_rect(
      @foundation.Rect(x=60.0, y=60.0, width=10.0, height=10.0),
      @foundation.Color::black(),
    )
    renderer.pop_clip()
    renderer.fill_rect(region, @foundation.Color::white())
    renderer.pop_clip()
  })
  let recorder = ClipRecorder()
  scene.replay(recorder, region~, fringe=0.0)
  assert_eq(recorder.draws, [[region, a], [region, a]])
  assert_eq(recorder.pushes, 2)
  assert_eq(recorder.pops, 2)
  assert_eq(recorder.stack, [])
  scene.replay(
    recorder,
    region=@foundation.Rect(x=0.0, y=0.0, width=0.0, height=0.0),
  )
  assert_eq(recorder.pushes, 2)
  assert_eq(recorder.pops, 2)
}
