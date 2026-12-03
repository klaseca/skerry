///|
test "nested blocks preserve drawing order clips and unique image resources" {
  let size = @foundation.Size(width=100.0, height=80.0)
  let rect = @foundation.Rect(x=10.0, y=12.0, width=20.0, height=18.0)
  let clip = @foundation.Rect(x=5.25, y=5.5, width=60.0, height=50.0)
  let image = @foundation.Image(width=1, height=1, b"\x00\x00\x00\xff")
  let recorder = @foundation.SceneRecorder(size)
  @foundation.SceneRenderer::clear(recorder, @foundation.Color::white())
  let calls = Ref(0)
  let block = recorder.record_fragment(fn() {
    calls.val += 1
    @foundation.SceneRenderer::push_clip(recorder, clip)
    ignore(
      recorder.record_fragment(fn() {
        @foundation.SceneRenderer::fill_rect(
          recorder,
          rect,
          @foundation.Color::black(),
        )
        @foundation.SceneRenderer::draw_image(
          recorder,
          image,
          image.placement(rect).unwrap(),
        )
      }),
    )
    @foundation.SceneRenderer::pop_clip(recorder)
    @foundation.SceneRenderer::fill_rect(
      recorder,
      rect,
      @foundation.Color::white(),
    )
  })
  let original = recorder.finish()
  @foundation.SceneRenderer::clear(recorder, @foundation.Color::white())
  assert_true(recorder.reuse_fragment(block))
  let reused = recorder.finish()
  let reference = scene_test(renderer => {
    renderer.clear(@foundation.Color::white())
    renderer.push_clip(clip)
    renderer.fill_rect(rect, @foundation.Color::black())
    renderer.draw_image(image, image.placement(rect).unwrap())
    renderer.pop_clip()
    renderer.fill_rect(rect, @foundation.Color::white())
  })
  assert_eq(calls.val, 1)
  assert_eq(reused.damage(original), None)
  assert_eq(reused.damage(reference), None)
  assert_eq(reused.images, ReadOnlyArray::from_array([image]))
  let actual = ClipRecorder()
  let expected = ClipRecorder()
  reused.replay(actual)
  reference.replay(expected)
  assert_eq(actual.draws, expected.draws)
  assert_eq(actual.stack, [])
  // Finishing without the retained block drops its images from the new scene.
  @foundation.SceneRenderer::clear(recorder, @foundation.Color::white())
  assert_true(recorder.finish().images.is_empty())
  assert_eq(original.images, ReadOnlyArray::from_array([image]))
}

///|
test "changing one nested block leaves unrelated conservative text bounds out of damage" {
  let size = @foundation.Size(width=100.0, height=80.0)
  let caret = @foundation.Rect(x=12.0, y=8.0, width=1.0, height=20.0)
  let recorder = @foundation.SceneRecorder(size)
  let unchanged = recorder.record_fragment(fn() {
    @foundation.SceneRenderer::draw_text(recorder, {
      text: "unchanged",
      frame: @foundation.Rect(x=0.0, y=50.0, width=90.0, height=20.0),
      baseline: 16.0,
      font: @foundation.FontSpec::default(),
      color: @foundation.Color::black(),
      align: TextStart,
    })
  })
  ignore(recorder.finish())
  let build = fn(visible) raise {
    let reused = Ref(false)
    @foundation.SceneRenderer::clear(recorder, @foundation.Color::white())
    ignore(
      recorder.record_fragment(fn() {
        reused.val = recorder.reuse_fragment(unchanged)
        ignore(
          recorder.record_fragment(fn() {
            if visible {
              @foundation.SceneRenderer::fill_rect(
                recorder,
                caret,
                @foundation.Color::black(),
              )
            }
          }),
        )
      }),
    )
    assert_true(reused.val)
    recorder.finish()
  }
  let before = build(true)
  let after = build(false)
  assert_eq(after.damage(before), Some(caret))
  assert_eq(before.damage(after), Some(caret))
}

///|
test "block reuse rejects a changed clip sequence without appending commands" {
  let size = @foundation.Size(width=100.0, height=80.0)
  let clip = @foundation.Rect(x=5.25, y=5.5, width=60.0, height=50.0)
  let recorder = @foundation.SceneRecorder(size)
  @foundation.SceneRenderer::push_clip(recorder, clip)
  let block = recorder.record_fragment(fn() {
    @foundation.SceneRenderer::fill_rect(
      recorder,
      clip,
      @foundation.Color::black(),
    )
  })
  ignore(recorder.finish())
  @foundation.SceneRenderer::push_clip(recorder, clip)
  @foundation.SceneRenderer::push_clip(recorder, clip)
  assert_false(recorder.reuse_fragment(block))
  let rejected = recorder.finish()
  assert_eq(rejected.damage(@foundation.SceneRecorder(size).finish()), None)
  assert_false(
    @foundation.SceneRecorder(Size(width=120.0, height=80.0)).reuse_fragment(
      block,
    ),
  )
}

///|
test "repeated nested blocks retain one image resource without expanding commands" {
  let recorder = @foundation.SceneRecorder(Size(width=100.0, height=80.0))
  let image = @foundation.Image(width=1, height=1, b"\x00\x00\x00\xff")
  let rect = @foundation.Rect(x=10.0, y=12.0, width=20.0, height=18.0)
  let mut block = recorder.record_fragment(fn() {
    @foundation.SceneRenderer::draw_image(
      recorder,
      image,
      image.placement(rect).unwrap(),
    )
  })
  for _ in 0..<16 {
    let child = block
    block = recorder.record_fragment(fn() {
      ignore(recorder.reuse_fragment(child))
      ignore(recorder.reuse_fragment(child))
    })
  }
  let scene = recorder.finish()
  assert_eq(scene.images, ReadOnlyArray::from_array([image]))
  assert_eq(scene.damage(scene), None)
}
