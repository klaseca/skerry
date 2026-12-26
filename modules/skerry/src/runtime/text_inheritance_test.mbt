///|
test "nested text inherits individual fields and local values win" {
  let red = @foundation.Color::rgb(r=190, g=30, b=20)
  let font = @foundation.FontSpec::default().size(19.0)
  let root = @runtime.mount(
    fn() {
      @typed.column()
      .style(
        @typed.FlexStyle()
        .font(font)
        .color(red)
        .align(TextEnd)
        .radius(9.0)
        .background(@style.surface_token),
      )
      .child(
        @typed.column().children([
          @typed.text("Inherited"),
          @typed.text("Override").style(
            @typed.TextStyle().color(@style.accent_token),
          ),
          @typed.text("Aligned").style(@typed.TextStyle().align(TextStart)),
        ]),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let renderer = StyleRecorder()
  root.paint(renderer, size=Size(width=240.0, height=150.0))
  let nodes = root.snapshot().unwrap().tree.nodes
  let accent = root.theme().resolve(@style.accent_token)
  for index, expected in [red, accent, red] {
    let style = nodes[index + 2].computed_style.unwrap()
    assert_eq(renderer.text[index].font, font)
    assert_eq(renderer.text[index].color, expected)
    assert_eq(style.color, Some(expected))
    assert_eq(style.align, Some(if index == 2 { TextStart } else { TextEnd }))
    assert_eq(style.background, None)
    assert_eq(style.radius, None)
  }
  assert_true(renderer.text[0].frame.origin.x > renderer.text[2].frame.origin.x)
}

///|
test "headless hover updates cached text through a row without transferring hover or measuring" {
  let normal = @foundation.Color::black()
  let hover = @foundation.Color::white()
  let root = @runtime.mount(
    fn() {
      @headless.Button::root()
      .style(
        @typed.FlexStyle()
        .color(normal)
        .hovered(@style.Appearance().color(hover)),
      )
      .child(@typed.row().child(@typed.text("Save")))
      .on_click(fn() { () })
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=48.0)
  ignore(root.record_scene(size~))
  let before = root.frame_stats()
  for index, color in [hover, normal, hover] {
    if index == 1 {
      root.pointer_leave()
    } else {
      ignore(root.pointer_move(size~, point=Point(x=5.0, y=5.0)))
    }
    let renderer = StyleRecorder()
    root.record_scene(size~).replay(renderer)
    let nodes = root.snapshot().unwrap().tree.nodes
    assert_eq(nodes[0].state.hovered, index != 1)
    assert_false(nodes[2].state.hovered)
    assert_eq(nodes[2].computed_style.unwrap().color, Some(color))
    assert_eq(renderer.text[0].color, color)
  }
  assert_eq(root.frame_stats().layout_count, before.layout_count)
  assert_eq(root.frame_stats().text_measure_count, before.text_measure_count)
}
