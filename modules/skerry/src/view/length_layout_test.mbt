///|
test "percentage height constraints preserve image aspect ratio" {
  let image = @foundation.Image(
    width=200,
    height=100,
    Bytes::make(80000, b'\x00'),
  )
  for
    (style, expected) in [
      (@fixture.ImageStyle().height(@style.Percent(50.0)), 50.0),
      (@fixture.ImageStyle().max_height(@style.Percent(50.0)), 50.0),
      (@fixture.ImageStyle().min_height(@style.Percent(120.0)), 120.0),
      (@fixture.ImageStyle().width(@style.Percent(50.0)), 75.0),
    ] {
    let c = @fixture.column(
        [@fixture.image(image, style=style.shrink(0.0))],
        style=@fixture.FlexStyle().align_items(Start),
      ).layout(
        size=@foundation.Size(width=300.0, height=100.0),
        text_layout_system=test_text_layout_system(),
      ).children[0]
    assert_eq((c.width, c.height), (expected * 2.0, expected))
  }
}

///|
test "percentage sizes and bounds use the padded content box" {
  let p = @style.FlexStyle()
    .padding(@foundation.Insets::all(10.0))
    .align_items(Start)
  let a = @style.FlexStyle().shrink(0.0)
  for
    s in [
      a.width(@style.Percent(50.0)).height(@style.Percent(50.0)),
      a
      .width(1.0)
      .height(1.0)
      .min_width(@style.Percent(50.0))
      .min_height(@style.Percent(50.0)),
      a
      .width(200.0)
      .height(200.0)
      .max_width(@style.Percent(50.0))
      .max_height(@style.Percent(50.0)),
    ] {
    for
      v in [
        @typed.row().style(p).child(@typed.row().style(s)).build(),
        @typed.column().style(p).child(@typed.column().style(s)).build(),
      ] {
      let c = v.layout(
          size=Size(width=100.0, height=100.0),
          text_layout_system=test_text_layout_system(),
        ).children[0]
      assert_eq((c.width, c.height), (40.0, 40.0))
    }
  }
}
