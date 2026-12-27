///|
fn scene_test(
  build : (&@foundation.SceneRenderer) -> Unit,
) -> @foundation.Scene {
  let recorder = @foundation.SceneRecorder(Size(width=100.0, height=80.0))
  build(recorder)
  recorder.finish()
}

///|
test "opacity changes damage the whole subtree but nested edits retain local bounds" {
  let left = @foundation.Rect(x=2.0, y=4.0, width=5.0, height=8.0)
  let right = @foundation.Rect(x=20.0, y=4.0, width=5.0, height=8.0)
  let build = fn(alpha, color) {
    scene_test(renderer => {
      renderer.with_opacity(alpha, fn() {
        renderer.fill_rect(left, @foundation.Color::black())
        renderer.fill_rect(right, color)
      })
    })
  }
  let one = build(0.5, @foundation.Color::black())
  assert_eq(one.damage(build(0.5, @foundation.Color::black())), None)
  assert_eq(one.damage(build(0.5, @foundation.Color::white())), Some(right))
  for alpha in [0.0, 0.2, 1.0] {
    let next = build(alpha, @foundation.Color::black())
    assert_eq(
      one.damage(next),
      Some(Rect(x=2.0, y=4.0, width=23.0, height=8.0)),
    )
    assert_eq(next.damage(one), one.damage(next))
  }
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
test "unchanged commands between two edits do not inflate scene damage" {
  let a = @foundation.Rect(x=10.0, y=10.0, width=10.0, height=10.0)
  let b = @foundation.Rect(x=30.0, y=10.0, width=10.0, height=10.0)
  let build = fn(swapped) {
    scene_test(renderer => {
      renderer.clear(@foundation.Color::white())
      renderer.fill_rect(
        a,
        if swapped {
          @foundation.Color::black()
        } else {
          @foundation.Color::accent()
        },
      )
      // Glyph bounds conservatively cover the viewport, even though this text
      // did not change when hover moved from one control to another.
      renderer.draw_text({
        text: "unchanged",
        frame: @foundation.Rect(x=5.0, y=50.0, width=90.0, height=20.0),
        baseline: 16.0,
        font: @foundation.FontSpec::default(),
        color: @foundation.Color::black(),
      })
      renderer.fill_rect(
        b,
        if swapped {
          @foundation.Color::accent()
        } else {
          @foundation.Color::black()
        },
      )
    })
  }
  let before = build(false)
  let after = build(true)
  let damage = Some(@foundation.Rect(x=10.0, y=10.0, width=30.0, height=10.0))
  assert_eq(after.damage(before), damage)
  assert_eq(before.damage(after), damage)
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
