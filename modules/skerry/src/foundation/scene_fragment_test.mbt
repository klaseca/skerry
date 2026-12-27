///|
test "images remain reachable through nested opacity scopes" {
  let image = @foundation.Image(width=1, height=1, b"\x00\x00\x00\xff")
  let rect = @foundation.Rect(x=2.0, y=4.0, width=8.0, height=8.0)
  let scene = scene_test(renderer => {
    renderer.with_opacity(0.7, fn() {
      renderer.with_opacity(0.4, fn() {
        renderer.draw_image(image, image.placement(rect).unwrap())
      })
    })
  })
  assert_eq(scene.images, ReadOnlyArray::from_array([image]))
}

///|
test "recorded fragments reuse commands and images only in the same clip and viewport" {
  let size = @foundation.Size(width=100.0, height=80.0)
  let image = @foundation.Image(width=1, height=1, b"\x00\x00\x00\xff")
  let rect = @foundation.Rect(x=10.0, y=10.0, width=20.0, height=20.0)
  let clip = @foundation.Rect(x=5.25, y=5.5, width=60.0, height=50.0)
  let calls = Ref(0)
  let build = fn(recorder : @foundation.SceneRecorder, previous) {
    if previous is Some(previous) && recorder.reuse_fragment(previous) {
      return previous
    }
    recorder.record_fragment(fn() {
      calls.val += 1
      @foundation.SceneRenderer::draw_image(
        recorder,
        image,
        image.placement(rect).unwrap(),
      )
    })
  }
  let first = @foundation.SceneRecorder(size)
  @foundation.SceneRenderer::push_clip(first, clip)
  let fragment = build(first, None)
  let initial = first.finish()
  let second = @foundation.SceneRecorder(size)
  @foundation.SceneRenderer::push_clip(second, clip)
  let reused_fragment = build(second, Some(fragment))
  let reused = second.finish()
  assert_eq(calls.val, 1)
  assert_true(physical_equal(fragment, reused_fragment))
  assert_eq(reused.damage(initial), None)
  assert_eq(reused.images, ReadOnlyArray::from_array([image]))
  let third = @foundation.SceneRecorder(size)
  @foundation.SceneRenderer::push_clip(third, clip)
  // The effective rectangle stays equal, but its antialiased clip sequence differs.
  @foundation.SceneRenderer::push_clip(third, clip)
  ignore(build(third, Some(fragment)))
  assert_eq(calls.val, 2)
  let resized = @foundation.SceneRecorder(
    @foundation.Size(width=120.0, height=80.0),
  )
  @foundation.SceneRenderer::push_clip(resized, clip)
  ignore(build(resized, Some(fragment)))
  assert_eq(calls.val, 3)
}
