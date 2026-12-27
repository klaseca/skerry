///|
test "Button construction and first scene" (b : @bench.T) {
  let system = @skia_text.text_layout_system()
  defer system.dispose()
  b.bench(name="build", fn() { b.keep(@controls.button("Save").build()) })
  fn first(name : String, count : Int32, item : () -> &@view.Content) {
    let size = @foundation.Size(width=160.0, height=48.0 * count.to_double())
    b.bench(name~, fn() {
      let root = @runtime.mount(
        fn() { @typed.column().children(Array::makei(count, _ => item())) },
        text_layout_system=system,
      )
      b.keep(root.record_scene(size~))
      root.dispose()
    })
  }
  first("text-100", 100, () => @typed.text("Save"))
  first("row-100", 100, () => @typed.row().child(@typed.text("Save")))
  first("headless-100", 100, () => {
    @headless.Button::root().child(@typed.text("Save"))
  })
  for n in [1, 10, 100] {
    first("first-\{n}", n, () => @controls.button("Save"))
  }
}

///|
test "Button updates on a mounted tree" (b : @bench.T) {
  let system = @skia_text.text_layout_system()
  defer system.dispose()
  let renderer = try! Renderer()
  defer renderer.dispose()
  for n in [1, 10, 100] {
    let height = n * 48
    let size = @foundation.Size(width=160.0, height=height.to_double())
    let label = @reactive.signal("Save")
    let root = @runtime.mount(
      fn() {
        let buttons : Array[&@view.Content] = Array::makei(n, i => {
          if i == 0 {
            @controls.button(label)
          } else {
            @controls.button("Save")
          }
        })
        @typed.column().children(buttons)
      },
      text_layout_system=system,
    )
    defer root.dispose()
    let initial = root.record_scene(size~)
    let layouts = root.frame_stats().layout_count
    let point = @foundation.Point(x=5.0, y=5.0)
    fn hover() -> Bool {
      ignore(root.pointer_move(size~, point~))
      let over = root.record_scene(size~)
      root.pointer_leave()
      let out = root.record_scene(size~)
      let enter_damage = over.damage(initial)
      let leave_damage = out.damage(over)
      enter_damage is Some(_) && leave_damage is Some(_)
    }
    assert_true(hover())
    assert_eq(root.frame_stats().layout_count, layouts)
    b.bench(name="hover-pair-\{n}", fn() { b.keep(hover()) })
    fn change_label() -> @foundation.Scene {
      label.set(if label.get() == "Save" { "Save as" } else { "Save" })
      root.record_scene(size~)
    }
    assert_true(change_label().damage(initial) is Some(_))
    assert_true(root.frame_stats().layout_count > layouts)
    b.bench(name="label-\{n}", fn() { b.keep(change_label()) })
    label.set("Save")
    ignore(root.record_scene(size~))
    let wide = @foundation.Size(width=200.0, height=size.height)
    let mut expanded = false
    b.bench(name="resize-\{n}", fn() {
      expanded = !expanded
      b.keep(root.record_scene(size=if expanded { wide } else { size }))
    })
    let pixels = Bytes::make(640 * height, b'\x00')
    let target = @render.RasterTarget(
      memory=raster_test_memory(pixels),
      width=160,
      height~,
      row_bytes=640,
      format=Bgra8888Premultiplied,
      scale=1.0,
    )
    try! renderer.render(root, target, @foundation.Color::white())
    b.bench(name="raster-\{n}", fn() {
      try! renderer.render(root, target, @foundation.Color::white())
    })
    b.keep(pixels)
  }
}
