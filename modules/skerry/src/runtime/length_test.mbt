///|
test "length bindings switch units and reset a token maximum" {
  let width = @reactive.signal(@style.Percent(50.0))
  let height = @reactive.signal(12.0)
  let limit = @reactive.signal(@style.Length::Auto)
  let token : @style.StyleToken[@style.FlexStyle] = @style.StyleToken("length")
  let root = @runtime.mount(
    fn() {
      @typed.column().child(
        @typed.row()
        .style_token(token)
        .style(
          @style.FlexStyle()
          .width(width)
          .height(height)
          .max_width(limit.bind())
          .min_height(@reactive.computed(() => height.get())),
        ),
      )
    },
    theme=Theme(
      styles=@style.Styles().set(token, @style.FlexStyle().max_width(8.0)),
    ),
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let frame = () => {
    ignore(root.record_scene(size=Size(width=200.0, height=120.0)))
    root.snapshot().unwrap().tree.nodes[1].frame.size
  }
  assert_eq(frame(), Size(width=100.0, height=12.0))
  width.set(Px(60.0))
  height.set(20.0)
  assert_eq(frame(), Size(width=60.0, height=20.0))
  limit.set(Percent(25.0))
  assert_eq(frame().width, 50.0)
  limit.set(Auto)
  width.set(Auto)
  assert_eq(frame().width, 200.0)
}
