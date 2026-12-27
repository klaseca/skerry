///|
test "zero opacity keeps hit testing while a live opacity update reuses layout" {
  let opacity = @reactive.signal(0.0)
  let clicks = Ref(0)
  let root = @runtime.mount(
    fn() {
      @headless.Button::root()
      .child(@typed.text("Transparent"))
      .style(
        @style.FlexStyle::computed(fn() {
          @style.FlexStyle().opacity(opacity.get())
        }),
      )
      .on_click(fn() { clicks.val += 1 })
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=60.0)
  let invisible = root.record_scene(size~)
  let count = root.frame_stats().layout_count
  assert_true(root.click_at(size~, point=Point(x=5.0, y=5.0)))
  assert_eq(clicks.val, 1)
  ignore(root.record_scene(size~))
  opacity.set(0.5)
  assert_eq(root.dirty(), NeedsPaint)
  let visible = root.record_scene(size~)
  assert_true(visible.damage(invisible) is Some(_))
  assert_eq(root.frame_stats().layout_count, count)
  let recorder = StyleRecorder()
  visible.replay(recorder)
  assert_eq(recorder.opacities, [0.5])
  assert_eq(@style.Appearance().opacity(-0.2).opacity, Some(0.0))
  assert_eq(@style.Appearance().opacity(1.5).opacity, Some(1.0))
}

///|
test "disabled button dims custom colors and accepts local state overrides" {
  let disabled = @reactive.signal(false)
  let ink = @foundation.Color::black()
  let root = @runtime.mount(
    fn() {
      let button = @controls.button("Save").style(
        @style.FlexStyle().background(ink).color(ink),
      )
      @typed.column()
      .disabled(disabled)
      .children([
        button,
        button.style(
          @style.FlexStyle().disabled(@style.Appearance().opacity(1.0)),
        ),
        @headless.Button::root().child(@typed.text("Plain")),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=150.0)
  let recorder = StyleRecorder()
  let initial = root.record_scene(size~)
  let layouts = root.frame_stats().layout_count
  initial.replay(recorder)
  assert_eq(recorder.opacities, [])
  disabled.set(true)
  let dimmed = root.record_scene(size~)
  assert_true(dimmed.damage(initial) is Some(_))
  dimmed.replay(recorder)
  assert_eq(recorder.opacities, [0.45])
  assert_eq(recorder.fills[0].0, ink)
  assert_eq(recorder.text[0].color, ink)
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[1].computed_style.unwrap().opacity, Some(0.45))
  assert_eq(nodes[3].computed_style.unwrap().opacity, Some(1.0))
  assert_eq(nodes[5].computed_style.unwrap().opacity, None)
  assert_eq(root.record_scene(size~).damage(dimmed), None)
  disabled.set(false)
  assert_eq(root.record_scene(size~).damage(initial), None)
  assert_eq(root.frame_stats().layout_count, layouts)
}

///|
test "nested opacity follows state order without affecting layout or hit testing" {
  let clicks = Ref(0)
  let style = @style.FlexStyle()
    .opacity(0.8)
    .hovered(@style.Appearance().opacity(0.7))
    .focused(@style.Appearance().opacity(0.6))
    .pressed(@style.Appearance().opacity(0.5))
  let root = @runtime.mount(
    fn() {
      @headless.Button::root()
      .style(style)
      .child(@typed.text("Press").style(@style.TextStyle().opacity(0.3)))
      .on_click(fn() { clicks.val += 1 })
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let recorder = StyleRecorder()
  let size = @foundation.Size(width=160.0, height=60.0)
  let point = @foundation.Point(x=15.0, y=10.0)
  root.paint(recorder, size~)
  let layouts = root.frame_stats().layout_count
  assert_eq(recorder.opacities, [0.8, 0.3])
  ignore(root.pointer_move(size~, point~))
  root.record_scene(size~).replay(recorder)
  assert_eq(recorder.opacities, [0.7, 0.3])
  assert_true(root.pointer_down(size~, point~))
  root.record_scene(size~).replay(recorder)
  assert_eq(recorder.opacities, [0.5, 0.3])
  assert_true(root.pointer_up(size~, point~))
  root.record_scene(size~).replay(recorder)
  assert_eq(recorder.opacities, [0.6, 0.3])
  assert_eq(clicks.val, 1)
  assert_eq(root.frame_stats().layout_count, layouts)
}
