///|
test "padded images preserve their content ratio for pixel and percentage heights" {
  let image = @foundation.Image(
    width=200,
    height=100,
    Bytes::make(80000, b'\x00'),
  )
  let base = @style.ImageStyle()
    .padding(@foundation.Insets::all(10.0))
    .shrink(0.0)
  for
    (style, height) in [
      (base.height(50.0), 50.0),
      (base.height(@style.Percent(50.0)), 50.0),
      (base.max_height(50.0), 50.0),
      (base.max_height(@style.Percent(50.0)), 50.0),
      (base.min_height(150.0), 150.0),
      (base.min_height(@style.Percent(150.0)), 150.0),
    ] {
    let c = @typed.column()
      .style(@style.FlexStyle().align_items(Start))
      .child(@typed.image(image).style(style))
      .build()
      .layout(
        size=Size(width=300.0, height=100.0),
        text_layout_system=test_text_layout_system(),
      ).children[0]
    assert_eq((c.width, c.height), ((height - 20.0) * 2.0 + 20.0, height))
  }
}

///|
test "box percentages follow the parent on resize" {
  let view = @typed.column()
    .style(@style.FlexStyle().align_items(Start))
    .child(
      @typed.box().style(
        @style.BoxStyle()
        .width(@style.Percent(50.0))
        .height(@style.Percent(50.0)),
      ),
    )
    .build()
  let state = @view.LayoutState(text_layout_system=test_text_layout_system())
  defer state.dispose()
  for width in [300.0, 120.0, 300.0] {
    let c = state.layout(view, size=Size(width~, height=100.0)).children[0]
    assert_eq((c.width, c.height), (width * 0.5, 50.0))
  }
}
