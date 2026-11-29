///|
fn scene_test(
  build : (&@foundation.SceneRenderer) -> Unit,
) -> @foundation.Scene {
  let recorder = @foundation.SceneRecorder(Size(width=100.0, height=80.0))
  build(recorder)
  recorder.finish()
}

///|
test "scene damage covers insertion removal and movement without unrelated background" {
  let caret = @foundation.Rect(x=12.0, y=8.0, width=1.0, height=20.0)
  let background = scene_test(renderer => {
    renderer.clear(@foundation.Color::white())
  })
  let visible = scene_test(fn(renderer) {
    renderer.clear(@foundation.Color::white())
    renderer.fill_rect(caret, @foundation.Color::black())
  })
  assert_eq(visible.damage(background), Some(caret))
  assert_eq(background.damage(visible), Some(caret))
  assert_eq(visible.damage(visible), None)
  let moved = scene_test(fn(renderer) {
    renderer.clear(@foundation.Color::white())
    renderer.fill_rect(
      @foundation.Rect(x=20.0, y=8.0, width=1.0, height=20.0),
      @foundation.Color::black(),
    )
  })
  assert_eq(
    moved.damage(visible),
    Some(@foundation.Rect(x=12.0, y=8.0, width=9.0, height=20.0)),
  )
}

///|
test "changed clips and glyphs invalidate their effective old and new drawing area" {
  let text : @foundation.TextRun = {
    text: "overhang",
    frame: @foundation.Rect(x=15.0, y=12.0, width=1.0, height=10.0),
    baseline: 8.0,
    font: @foundation.FontSpec::default(),
    color: @foundation.Color::black(),
    align: TextStart,
  }
  let first = scene_test(fn(renderer) {
    renderer.push_clip(
      @foundation.Rect(x=10.0, y=10.0, width=30.0, height=30.0),
    )
    renderer.draw_text(text)
    renderer.pop_clip()
  })
  let next = scene_test(fn(renderer) {
    renderer.push_clip(
      @foundation.Rect(x=20.0, y=10.0, width=30.0, height=30.0),
    )
    renderer.draw_text({ ..text, text: "changed", })
    renderer.pop_clip()
  })
  assert_eq(
    next.damage(first),
    Some(@foundation.Rect(x=10.0, y=10.0, width=40.0, height=30.0)),
  )
}

///|
test "finishing a recorder detaches scene commands and viewport changes invalidate fully" {
  let recorder = @foundation.SceneRecorder(Size(width=100.0, height=80.0))
  @foundation.SceneRenderer::clear(recorder, @foundation.Color::white())
  let first = recorder.finish()
  @foundation.SceneRenderer::clear(recorder, @foundation.Color::black())
  let next = recorder.finish()
  assert_eq(
    next.damage(first),
    Some(@foundation.Rect(x=0.0, y=0.0, width=100.0, height=80.0)),
  )
  let resized = @foundation.SceneRecorder(Size(width=60.0, height=40.0)).finish()
  assert_eq(
    resized.damage(first),
    Some(@foundation.Rect(x=0.0, y=0.0, width=60.0, height=40.0)),
  )
}
