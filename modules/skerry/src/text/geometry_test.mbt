///|
test "simple geometry follows hard breaks and keeps scalar indices across UTF-16 text" {
  let system = test_text_layout_system()
  defer system.dispose()
  assert_eq(system.minimum_width("\n", @foundation.FontSpec::default()), 0.0)
  let result = system.layout(
    @text.TextLayoutInput(
      text="a😀\ncd",
      font=@foundation.FontSpec::default().size(10.0),
    ),
  )
  assert_eq(result.caret_rect(2).origin, @foundation.Point(x=12.0, y=0.0))
  assert_eq(result.caret_rect(3).origin, @foundation.Point(x=0.0, y=12.5))
  assert_eq(result.hit_test(@foundation.Point(x=7.0, y=13.0)), 4)
  let selection = result.selection_rects(0, 5)
  assert_eq(selection.map(rect => rect.origin.y), [0.0, 12.5])
  assert_eq(selection.map(rect => rect.size.width), [12.0, 12.0])
  assert_eq(result.selection_rects(5, 0), selection)
  assert_eq(result.caret_rect(100).origin.x, 12.0)
  assert_eq(result.hit_test(@foundation.Point(x=-100.0, y=-100.0)), 0)
}

///|
test "simple geometry follows soft wrapping without inventing source characters" {
  let system = test_text_layout_system()
  defer system.dispose()
  let result = system.layout(
    @text.TextLayoutInput(
      text="abcd",
      font=@foundation.FontSpec::default().size(10.0),
      max_width=Some(13.0),
    ),
  )
  assert_eq(result.caret_rect(2).origin, @foundation.Point(x=0.0, y=12.5))
  assert_eq(result.hit_test(@foundation.Point(x=6.0, y=13.0)), 3)
  assert_eq(result.selection_rects(1, 3).map(rect => rect.size.width), [
    6.0, 6.0,
  ])
  assert_true(result.selection_rects(2, 2).is_empty())
}
